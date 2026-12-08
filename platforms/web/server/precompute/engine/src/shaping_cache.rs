//! `FaceShapingCache`: per-record shaping state that depends only on the
//! record's sfnt bytes, kept for the record's lifetime so `shape_record` stops
//! rebuilding it on every call.
//!
//! - `ShaperData` holds harfrust's parsed GSUB/GPOS/AAT lookup tables; building
//!   it walks every lookup of the face.
//! - `ShaperInstance` holds the variation coordinates of one `wght` value.
//! - `ShapePlan` holds the compiled feature map for one (script, language,
//!   instance, feature list) combination; harfrust compiles one per `shape`
//!   call when the caller passes none.
//! - Outline control bounds of CFF and varied glyphs, which `glyph_extents`
//!   otherwise draws on every call.
//!
//! Every entry is a pure function of the record bytes and the key, so a cached
//! value equals the value a fresh build returns, and cache state never changes
//! output bytes. The record's `sfnt` must not change after the first shaping
//! call; records reach sessions as `Arc<FontRecord>` and are not mutated.

use std::collections::HashMap;
use std::sync::{Arc, Mutex, OnceLock, RwLock};

/// The key of a variation instance: the bits of the `wght` value
/// `variation_weight` returns, `None` for the default instance.
pub(crate) type InstanceKey = Option<u32>;

/// The inputs `ShapePlan::new` reads besides the face and the instance.
/// Direction is always left to right in this crate, so it is not part of the
/// key.
#[derive(Clone, PartialEq, Eq, Hash)]
pub(crate) struct PlanKey {
    pub instance: InstanceKey,
    pub script: [u8; 4],
    pub locale: String,
    pub features: Vec<String>,
}

#[derive(Default)]
pub struct FaceShapingCache {
    shaper_data: OnceLock<harfrust::ShaperData>,
    instances: RwLock<HashMap<u32, Arc<harfrust::ShaperInstance>>>,
    plans: RwLock<HashMap<PlanKey, Arc<harfrust::ShapePlan>>>,
    /// Outline control bounds by `(glyph id, instance)`, in font units.
    outline_extents: RwLock<HashMap<(u32, InstanceKey), Option<[i32; 4]>>>,
    /// Serializes plan compilation so concurrent workers compile each plan once.
    plan_build: Mutex<()>,
}

impl std::fmt::Debug for FaceShapingCache {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str("FaceShapingCache")
    }
}

/// Cache state is derived data, so two records compare by their own fields.
impl PartialEq for FaceShapingCache {
    fn eq(&self, _other: &Self) -> bool {
        true
    }
}

impl FaceShapingCache {
    pub(crate) fn shaper_data(&self, font: &harfrust::FontRef) -> &harfrust::ShaperData {
        self.shaper_data
            .get_or_init(|| harfrust::ShaperData::new(font))
    }

    pub(crate) fn instance(
        &self,
        font: &harfrust::FontRef,
        weight: f32,
    ) -> Arc<harfrust::ShaperInstance> {
        let key = weight.to_bits();
        if let Some(instance) = crate::parallel::recover(self.instances.read()).get(&key) {
            return instance.clone();
        }
        let instance = Arc::new(harfrust::ShaperInstance::from_variations(
            font,
            [harfrust::Variation {
                tag: harfrust::Tag::new(b"wght"),
                value: weight,
            }],
        ));
        crate::parallel::recover(self.instances.write())
            .entry(key)
            .or_insert(instance)
            .clone()
    }

    pub(crate) fn plan(
        &self,
        key: &PlanKey,
        build: impl FnOnce() -> harfrust::ShapePlan,
    ) -> Arc<harfrust::ShapePlan> {
        if let Some(plan) = crate::parallel::recover(self.plans.read()).get(key) {
            return plan.clone();
        }
        let _building = crate::parallel::recover(self.plan_build.lock());
        if let Some(plan) = crate::parallel::recover(self.plans.read()).get(key) {
            return plan.clone();
        }
        let plan = Arc::new(build());
        crate::parallel::recover(self.plans.write()).insert(key.clone(), plan.clone());
        plan
    }

    pub(crate) fn outline_extents(
        &self,
        glyph: u32,
        instance: InstanceKey,
        draw: impl FnOnce() -> Option<[i32; 4]>,
    ) -> Option<[i32; 4]> {
        let key = (glyph, instance);
        if let Some(extents) = crate::parallel::recover(self.outline_extents.read()).get(&key) {
            return *extents;
        }
        let extents = draw();
        crate::parallel::recover(self.outline_extents.write()).insert(key, extents);
        extents
    }
}
