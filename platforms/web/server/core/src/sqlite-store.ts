// The SQLite reference store (ADR 0052): one ready-made PersistentCacheStore
// over the host runtime's built-in SQLite. node:sqlite is probed first, then
// bun:sqlite; runtimes without either (including Deno, which ships no
// built-in sqlite module) reject the factory by name and their hosts bring
// their own store. Entry bytes stay opaque rows addressed by the SDK's
// address strings; write batches land in one transaction. The Article index
// (articles and their content-hash sets) lives in two tables of its own, so
// an entry prune never touches index rows.

import { mkdirSync } from "node:fs";
import { dirname } from "node:path";

import type { ArticleIndexRecord, PersistentCacheStore } from "./persistence.js";

/** The shared surface of the probed sqlite modules. */
interface SqliteStatement {
  run(...parameters: unknown[]): { changes: number | bigint };
  all(...parameters: unknown[]): unknown[];
}

interface SqliteDatabase {
  prepare(sql: string): SqliteStatement;
  exec(sql: string): unknown;
  close(): void;
}

/** One sqlite-backed store plus its maintenance entries. */
export interface SqliteCacheStore extends PersistentCacheStore {
  /**
   * Drops entries of one context that are not in the keep list. Returns the
   * number of rows removed; other contexts are untouched.
   */
  prune(context: string, keep: readonly string[]): number;
  /**
   * Bucket-scoped eviction (ADR 0052 BucketIntersectionEviction): within the
   * entries this bucket's article rows attribute, keeps the keep list and
   * everything other buckets' rows reference; trims the bucket's hash rows
   * to the list and drops emptied article rows. Returns the entry count
   * removed; other buckets, unattributed entries and other contexts stay.
   */
  pruneBucket(context: string, bucket: string, keep: readonly string[]): number;
  /**
   * Deletes every entry, article row and hash row that belongs to a context
   * outside `contexts`. A context fingerprint rotates when the engine or its
   * inputs change, and the old context's rows are unreachable afterwards. A
   * host serving a fixed context set usually declares it at open
   * (createSqliteCacheStore options.contexts) instead of calling this; the
   * method stays for stores shared beyond what one open call can list. An
   * empty list removes nothing. Returns the entry count removed.
   */
  dropOtherContexts(contexts: readonly string[]): number;
  /**
   * Rebuilds the file when deleted rows left free pages inside it, returning
   * the space to the filesystem. Reads the free-page count first, so a file
   * without free pages returns at once.
   */
  compact(): void;
  /**
   * Records article-index rows (ADR 0052 Article layer), replacing the rows
   * of the same article keys.
   */
  recordArticles(context: string, articles: readonly ArticleIndexRecord[]): void;
  /** Reads every article row of one context, ordered by article key. */
  readArticles(context: string): ArticleIndexRecord[];
  /** Deletes article rows by key; returns the row count removed. */
  deleteArticles(context: string, articleKeys: readonly string[]): number;
  /** Closes the database; later calls report by name. */
  close(): void;
}

async function openDatabase(path: string): Promise<SqliteDatabase> {
  try {
    const mod = await import("node:sqlite");
    return new mod.DatabaseSync(path);
  } catch {
    // Fall through to the next runtime's module.
  }
  // The bun specifier rides in a variable so TypeScript does not resolve it
  // as a module this package cannot type; the probed module is structural.
  const bunSpecifier = "bun:sqlite";
  try {
    const mod = await import(bunSpecifier);
    // bun names the constructor Database; node names it DatabaseSync.
    const DatabaseConstructor = mod.Database ?? mod.DatabaseSync;
    return new DatabaseConstructor(path);
  } catch {
    // No probed module loaded.
  }
  throw new Error("SqliteCacheStoreUnavailable");
}

const isBytes = (value: unknown): value is Uint8Array => value instanceof Uint8Array;

// The file's structure version, kept in SQLite's user_version. Content
// versioning does not live here: record bytes are opaque and invalidate
// through the context fingerprint. A structure mismatch refuses by name;
// the file is a cache, so the host may delete it and rebuild.
const SCHEMA_VERSION = 2;
const BUSY_TIMEOUT_MS = 5000;

const CREATE_ENTRIES =
  "CREATE TABLE IF NOT EXISTS tiqian_cache_entries (" +
  "address TEXT PRIMARY KEY, bytes BLOB NOT NULL);";
// Structure 2 adds the Article index tables (ADR 0052): articles tag keys
// to buckets, article hashes hold each article's full content-hash set.
// Contexts stay in their own columns because one file serves every lane.
const CREATE_ARTICLES =
  "CREATE TABLE IF NOT EXISTS tiqian_cache_articles (" +
  "context TEXT NOT NULL, article_key TEXT NOT NULL, bucket TEXT NOT NULL, " +
  "PRIMARY KEY (context, article_key));";
const CREATE_ARTICLE_HASHES =
  "CREATE TABLE IF NOT EXISTS tiqian_cache_article_hashes (" +
  "context TEXT NOT NULL, article_key TEXT NOT NULL, content_hash TEXT NOT NULL, " +
  "PRIMARY KEY (context, article_key, content_hash));";

function schemaVersion(db: SqliteDatabase): number {
  const row = db.prepare("PRAGMA user_version;").all()[0];
  const version = (row as { user_version?: unknown }).user_version;
  return typeof version === "number" ? version : 0;
}

function migrate(db: SqliteDatabase): void {
  // A current cache can be opened while another connection writes.
  const tables = db.prepare(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN " +
      "('tiqian_cache_entries', 'tiqian_cache_articles', 'tiqian_cache_article_hashes');",
  );
  if (schemaVersion(db) === SCHEMA_VERSION && tables.all().length === 3) return;

  db.exec("BEGIN IMMEDIATE;");
  try {
    // Another connection may have migrated while this one waited.
    const current = schemaVersion(db);
    if (current !== 0 && current !== 1 && current !== SCHEMA_VERSION) {
      throw new Error(
        current > SCHEMA_VERSION
          ? "SqliteCacheStoreSchemaNewer"
          : "SqliteCacheStoreSchemaUnknown",
      );
    }
    if (current !== SCHEMA_VERSION || tables.all().length !== 3) {
      db.exec(CREATE_ENTRIES + CREATE_ARTICLES + CREATE_ARTICLE_HASHES);
      db.exec(`PRAGMA user_version = ${SCHEMA_VERSION};`);
    }
    db.exec("COMMIT;");
  } catch (error) {
    db.exec("ROLLBACK;");
    throw error;
  }
}

async function initializeDatabase(db: SqliteDatabase): Promise<void> {
  db.exec(`PRAGMA busy_timeout = ${BUSY_TIMEOUT_MS};`);
  const deadline = Date.now() + BUSY_TIMEOUT_MS;
  for (;;) {
    try {
      const mode = db.prepare("PRAGMA journal_mode;").all()[0] as { journal_mode?: unknown };
      if (mode.journal_mode !== "wal") db.exec("PRAGMA journal_mode = WAL;");
      migrate(db);
      return;
    } catch (error) {
      // SQLite may skip its busy handler when two cold connections try to upgrade a lock.
      const failure = error as { code?: unknown; errcode?: unknown } | null;
      const primary = typeof failure?.errcode === "number" ? failure.errcode & 0xff : 0;
      const busy = primary === 5 || primary === 6 ||
        failure?.code === "SQLITE_BUSY" || failure?.code === "SQLITE_LOCKED";
      if (!busy || Date.now() >= deadline) throw error;
      await new Promise<void>((resolve) => setTimeout(resolve, 25));
    }
  }
}

/**
 * Opens (or creates) the database at `path`. The parent directory is created
 * when missing; the file belongs to the caller's cache directory policy.
 *
 * `options.contexts` declares the full set of contexts this file serves: at
 * open, rows of every other context drop (entries, article rows and hash
 * rows) and the file rebuilds around the survivors. Omit it when the file
 * serves contexts this caller cannot list. The rebuild also runs without a
 * declaration whenever earlier deletes left free pages inside the file.
 */
export async function createSqliteCacheStore(
  path: string,
  options?: { contexts?: readonly string[] },
): Promise<SqliteCacheStore> {
  mkdirSync(dirname(path), { recursive: true });
  const db = await openDatabase(path);
  // A failed open must release the handle: an open sqlite file blocks
  // deleting the cache directory on Windows.
  try {
    await initializeDatabase(db);
    db.exec("CREATE TEMP TABLE IF NOT EXISTS keep_list (address TEXT PRIMARY KEY);");
    db.exec(
      "CREATE TEMP TABLE IF NOT EXISTS keep_hashes (content_hash TEXT PRIMARY KEY);",
    );
    db.exec("CREATE TEMP TABLE IF NOT EXISTS keep_contexts (context TEXT PRIMARY KEY);");
  } catch (error) {
    db.close();
    throw error;
  }
  const readStatement = db.prepare("SELECT bytes FROM tiqian_cache_entries WHERE address = ?;");
  const writeStatement = db.prepare(
    "INSERT OR REPLACE INTO tiqian_cache_entries (address, bytes) VALUES (?, ?);",
  );
  const clearKeepStatement = db.prepare("DELETE FROM keep_list;");
  const keepStatement = db.prepare(
    "INSERT OR REPLACE INTO keep_list (address) VALUES (?);",
  );
  const clearKeepHashesStatement = db.prepare("DELETE FROM keep_hashes;");
  const keepHashStatement = db.prepare(
    "INSERT OR REPLACE INTO keep_hashes (content_hash) VALUES (?);",
  );
  const pruneStatement = db.prepare(
    "DELETE FROM tiqian_cache_entries WHERE address LIKE ? AND address NOT IN " +
      "(SELECT address FROM keep_list);",
  );
  // Bucket-scoped eviction in one pass over the index: the entry must sit
  // under this bucket's rows (scope), miss the keep list and miss every
  // other bucket's rows (cross-bucket shares survive). The row trim and the
  // emptied-article sweep run after the entry delete, inside the same
  // transaction, so the scope stays readable while it is computed from.
  const pruneBucketEntriesStatement = db.prepare(
    "DELETE FROM tiqian_cache_entries WHERE address LIKE ? AND address IN " +
      "(SELECT ? || ':' || h.content_hash FROM tiqian_cache_article_hashes h " +
      "JOIN tiqian_cache_articles a ON a.context = h.context " +
      "AND a.article_key = h.article_key WHERE h.context = ? AND a.bucket = ?) " +
      "AND address NOT IN (SELECT address FROM keep_list) AND address NOT IN " +
      "(SELECT ? || ':' || h.content_hash FROM tiqian_cache_article_hashes h " +
      "JOIN tiqian_cache_articles a ON a.context = h.context " +
      "AND a.article_key = h.article_key WHERE h.context = ? AND a.bucket <> ?);",
  );
  const trimBucketHashesStatement = db.prepare(
    "DELETE FROM tiqian_cache_article_hashes WHERE context = ? AND " +
      "content_hash NOT IN (SELECT content_hash FROM keep_hashes) AND " +
      "article_key IN (SELECT article_key FROM tiqian_cache_articles " +
      "WHERE context = ? AND bucket = ?);",
  );
  const dropEmptiedArticlesStatement = db.prepare(
    "DELETE FROM tiqian_cache_articles WHERE context = ? AND bucket = ? AND " +
      "article_key NOT IN (SELECT article_key FROM tiqian_cache_article_hashes " +
      "WHERE context = ?);",
  );
  // Superseded-context drop: an entry address is `context:hash`, so the
  // context falls out of the address prefix; the article tables key by their
  // own context column. An address without its colon parses to a context no
  // keep list carries, so malformed rows go with the drop.
  const clearKeepContextsStatement = db.prepare("DELETE FROM keep_contexts;");
  const keepContextStatement = db.prepare(
    "INSERT OR REPLACE INTO keep_contexts (context) VALUES (?);",
  );
  const foreignContext = " NOT IN (SELECT context FROM keep_contexts)";
  const foreignAddress = "substr(address, 1, instr(address, ':') - 1)" + foreignContext;
  const foreignArticle = "context" + foreignContext;
  const findForeignContextStatement = db.prepare(
    "SELECT 1 FROM tiqian_cache_entries WHERE " + foreignAddress +
      " UNION ALL SELECT 1 FROM tiqian_cache_articles WHERE " + foreignArticle +
      " UNION ALL SELECT 1 FROM tiqian_cache_article_hashes WHERE " + foreignArticle + " LIMIT 1;",
  );
  const dropForeignEntriesStatement = db.prepare(
    "DELETE FROM tiqian_cache_entries WHERE " + foreignAddress + ";",
  );
  const dropForeignArticlesStatement = db.prepare(
    "DELETE FROM tiqian_cache_articles WHERE " + foreignArticle + ";",
  );
  const dropForeignHashesStatement = db.prepare(
    "DELETE FROM tiqian_cache_article_hashes WHERE " + foreignArticle + ";",
  );
  const freelistStatement = db.prepare("PRAGMA freelist_count;");
  const deleteArticleStatement = db.prepare(
    "DELETE FROM tiqian_cache_articles WHERE context = ? AND article_key = ?;",
  );
  const deleteArticleHashesStatement = db.prepare(
    "DELETE FROM tiqian_cache_article_hashes WHERE context = ? AND article_key = ?;",
  );
  const insertArticleStatement = db.prepare(
    "INSERT INTO tiqian_cache_articles (context, article_key, bucket) VALUES (?, ?, ?);",
  );
  const insertArticleHashStatement = db.prepare(
    "INSERT INTO tiqian_cache_article_hashes (context, article_key, content_hash) " +
      "VALUES (?, ?, ?);",
  );
  const readArticlesStatement = db.prepare(
    "SELECT article_key, bucket FROM tiqian_cache_articles WHERE context = ? " +
      "ORDER BY article_key;",
  );
  const readArticleHashesStatement = db.prepare(
    "SELECT article_key, content_hash FROM tiqian_cache_article_hashes " +
      "WHERE context = ? ORDER BY article_key, content_hash;",
  );
  let closed = false;
  const guard = (): void => {
    if (closed) {
      throw new Error("SqliteCacheStoreClosed");
    }
  };
  const runDropOtherContexts = (contexts: readonly string[], skipIfCurrent = false): number => {
    // An empty keep list would drop the whole file; a host without lanes
    // keeps its rows instead of losing them to a vacuous call.
    if (contexts.length === 0) return 0;
    // Each connection owns its temporary keep list.
    clearKeepContextsStatement.run();
    for (const context of contexts) {
      keepContextStatement.run(context);
    }
    if (skipIfCurrent && findForeignContextStatement.all().length === 0) return 0;

    db.exec("BEGIN IMMEDIATE;");
    try {
      const entriesRemoved = Number(dropForeignEntriesStatement.run().changes);
      dropForeignArticlesStatement.run();
      dropForeignHashesStatement.run();
      db.exec("COMMIT;");
      return entriesRemoved;
    } catch (error) {
      db.exec("ROLLBACK;");
      throw error;
    }
  };
  const runCompact = (waitForWriter = true): void => {
    const row = freelistStatement.all()[0];
    const freelist = (row as { freelist_count?: unknown }).freelist_count;
    if (typeof freelist !== "number" || freelist === 0) return;
    // Deleted rows sit on the file's free list until a rebuild moves the
    // remaining rows into a fresh file. A concurrent connection can hold
    // the lock the rebuild needs; the rows are already durable, so a
    // failed rebuild waits for the next open instead of failing the host.
    if (!waitForWriter) db.exec("PRAGMA busy_timeout = 0;");
    try {
      db.exec("VACUUM;");
    } catch {
      // The free list keeps the space; the next compact reclaims it.
    } finally {
      if (!waitForWriter) db.exec(`PRAGMA busy_timeout = ${BUSY_TIMEOUT_MS};`);
    }
  };
  // Init maintenance: declared contexts drop out whole, then one rebuild
  // covers both the drop and whatever earlier deletes left behind.
  try {
    if (options?.contexts !== undefined) {
      runDropOtherContexts(options.contexts, true);
    }
    runCompact(false);
  } catch (error) {
    db.close();
    throw error;
  }
  return {
    read(addresses: readonly string[]): Map<string, Uint8Array> {
      guard();
      const found = new Map<string, Uint8Array>();
      for (const address of addresses) {
        const rows = readStatement.all(address);
        const row = rows[0];
        if (row === undefined) continue;
        // One row per primary key; a row without bytes cannot occur through
        // this store's writes, and an external edit is skipped rather than
        // trusted.
        const value = (row as { bytes?: unknown }).bytes;
        if (isBytes(value)) {
          found.set(address, value);
        }
      }
      return found;
    },
    write(entries: readonly (readonly [string, Uint8Array])[]): void {
      guard();
      db.exec("BEGIN IMMEDIATE;");
      try {
        for (const [address, blob] of entries) {
          writeStatement.run(address, blob);
        }
        db.exec("COMMIT;");
      } catch (error) {
        db.exec("ROLLBACK;");
        throw error;
      }
    },
    prune(context: string, keep: readonly string[]): number {
      guard();
      db.exec("BEGIN IMMEDIATE;");
      try {
        clearKeepStatement.run();
        for (const address of keep) {
          keepStatement.run(address);
        }
        // Context fingerprints are hex, so the prefix match carries no LIKE
        // wildcards of its own.
        const outcome = pruneStatement.run(`${context}:%`);
        db.exec("COMMIT;");
        return Number(outcome.changes);
      } catch (error) {
        db.exec("ROLLBACK;");
        throw error;
      }
    },
    pruneBucket(context: string, bucket: string, keep: readonly string[]): number {
      guard();
      db.exec("BEGIN IMMEDIATE;");
      try {
        clearKeepStatement.run();
        clearKeepHashesStatement.run();
        for (const contentHash of keep) {
          keepStatement.run(`${context}:${contentHash}`);
          keepHashStatement.run(contentHash);
        }
        const outcome = pruneBucketEntriesStatement.run(
          `${context}:%`,
          context,
          context,
          bucket,
          context,
          context,
          bucket,
        );
        trimBucketHashesStatement.run(context, context, bucket);
        dropEmptiedArticlesStatement.run(context, bucket, context);
        db.exec("COMMIT;");
        return Number(outcome.changes);
      } catch (error) {
        db.exec("ROLLBACK;");
        throw error;
      }
    },
    dropOtherContexts(contexts: readonly string[]): number {
      guard();
      return runDropOtherContexts(contexts);
    },
    compact(): void {
      guard();
      runCompact();
    },
    close(): void {
      guard();
      closed = true;
      db.close();
    },
    recordArticles(context: string, articles: readonly ArticleIndexRecord[]): void {
      guard();
      db.exec("BEGIN IMMEDIATE;");
      try {
        for (const article of articles) {
          // The replacement drops the article's previous hashes first, so a
          // shrunken article does not keep pins on entries it no longer
          // references.
          deleteArticleStatement.run(context, article.articleKey);
          deleteArticleHashesStatement.run(context, article.articleKey);
          insertArticleStatement.run(context, article.articleKey, article.bucket);
          for (const contentHash of article.contentHashes) {
            insertArticleHashStatement.run(context, article.articleKey, contentHash);
          }
        }
        db.exec("COMMIT;");
      } catch (error) {
        db.exec("ROLLBACK;");
        throw error;
      }
    },
    readArticles(context: string): ArticleIndexRecord[] {
      guard();
      const hashes = new Map<string, string[]>();
      for (const row of readArticleHashesStatement.all(context)) {
        const { article_key: articleKey, content_hash: contentHash } =
          row as { article_key: string; content_hash: string };
        const list = hashes.get(articleKey);
        if (list === undefined) {
          hashes.set(articleKey, [contentHash]);
        } else {
          list.push(contentHash);
        }
      }
      return readArticlesStatement.all(context).map(
        (row) => {
          const { article_key: articleKey, bucket } =
            row as { article_key: string; bucket: string };
          return {
            articleKey,
            bucket,
            contentHashes: hashes.get(articleKey) ?? [],
          };
        },
      );
    },
    deleteArticles(context: string, articleKeys: readonly string[]): number {
      guard();
      db.exec("BEGIN IMMEDIATE;");
      try {
        let removed = 0;
        for (const articleKey of articleKeys) {
          deleteArticleHashesStatement.run(context, articleKey);
          const outcome = deleteArticleStatement.run(context, articleKey);
          removed += Number(outcome.changes);
        }
        db.exec("COMMIT;");
        return removed;
      } catch (error) {
        db.exec("ROLLBACK;");
        throw error;
      }
    },
  };
}
