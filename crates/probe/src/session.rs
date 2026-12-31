use std::sync::Arc;

use async_channel::Receiver;
use hidpp::{
    channel::HidppChannel,
    device::Device,
    feature::{CreatableFeature, FeatureType},
};
use unixlogic_hid::{BLUETOOTH_DEVICE_INDEX, HidrawChannel, MouseNode};

use crate::BoxError;

/// One entry of the mouse's feature table.
pub struct FeatureEntry {
    pub index: u8,
    pub id: u16,
    pub version: u8,
    pub kind: FeatureType,
}

/// An open connection to the mouse, valid until it disconnects.
pub struct Session {
    pub device: Device,
    pub features: Vec<FeatureEntry>,
    /// Yields once when the mouse disconnects.
    pub lost: Receiver<()>,
    channel: Arc<HidppChannel>,
}

impl Session {
    pub async fn open(node: &MouseNode) -> Result<Self, BoxError> {
        let (raw, lost) = HidrawChannel::open(node)
            .map_err(|error| format!("{}: {error}", node.dev_path.display()))?;
        let channel = Arc::new(HidppChannel::from_raw_channel(raw).await?);
        let mut device = Device::new(Arc::clone(&channel), BLUETOOTH_DEVICE_INDEX).await?;
        let table = device
            .enumerate_features()
            .await?
            .ok_or("il mouse non espone l'elenco delle funzioni")?;
        let features = (1u8..)
            .zip(table)
            .map(|(index, feature)| FeatureEntry {
                index,
                id: feature.id,
                version: feature.version,
                kind: feature.typ,
            })
            .collect();
        Ok(Self {
            device,
            features,
            lost,
            channel,
        })
    }

    pub fn entry(&self, id: u16) -> Option<&FeatureEntry> {
        self.features.iter().find(|feature| feature.id == id)
    }

    /// A handle to feature `F`, or `None` if this mouse does not have it.
    pub fn feature<F: CreatableFeature>(&self) -> Option<Arc<F>> {
        let entry = self.entry(F::ID)?;
        Some(Arc::new(F::new(
            Arc::clone(&self.channel),
            self.device.device_index,
            entry.index,
        )))
    }

    pub fn supports_short(&self) -> bool {
        self.channel.supports_short
    }

    pub fn supports_long(&self) -> bool {
        self.channel.supports_long
    }
}
