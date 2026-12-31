use std::{
    fs, io,
    path::{Path, PathBuf},
};

use unixlogic_core::model::{self, Model};

const BUS_BLUETOOTH: u16 = 0x0005;
const VENDOR_LOGITECH: u16 = 0x046D;
/// HID++ device index of a mouse connected directly over Bluetooth.
const BLUETOOTH_DEVICE_INDEX: u8 = 0xFF;
const SYSFS_HIDRAW: &str = "/sys/class/hidraw";

/// Bus, vendor and product of a HID device.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct HidId {
    pub bus: u16,
    pub vendor: u16,
    pub product: u16,
}

/// A hidraw node that belongs to a supported mouse.
#[derive(Clone, Debug)]
pub struct MouseNode {
    pub dev_path: PathBuf,
    pub id: HidId,
    pub model: &'static Model,
    /// Where the mouse answers on this connection.
    pub device_index: u8,
}

/// Returns the first connected mouse of a known model, if any.
pub fn find_mouse() -> io::Result<Option<MouseNode>> {
    for entry in fs::read_dir(SYSFS_HIDRAW)? {
        let entry = entry?;
        // The node can vanish between the listing and this read.
        let Ok(uevent) = fs::read_to_string(entry.path().join("device/uevent")) else {
            continue;
        };
        let Some(id) = parse_hid_id(&uevent) else {
            continue;
        };
        if let Some(model) = supported(id) {
            return Ok(Some(MouseNode {
                dev_path: Path::new("/dev").join(entry.file_name()),
                id,
                model,
                device_index: BLUETOOTH_DEVICE_INDEX,
            }));
        }
    }
    Ok(None)
}

fn supported(id: HidId) -> Option<&'static Model> {
    (id.bus == BUS_BLUETOOTH && id.vendor == VENDOR_LOGITECH)
        .then(|| model::by_bluetooth_product(id.product))
        .flatten()
}

/// Reads `HID_ID=0005:0000046D:0000B034`. The uevent file also holds the
/// Bluetooth address (`HID_UNIQ`), which is deliberately never read.
fn parse_hid_id(uevent: &str) -> Option<HidId> {
    let value = uevent
        .lines()
        .find_map(|line| line.strip_prefix("HID_ID="))?;
    let mut parts = value
        .split(':')
        .map(|part| u32::from_str_radix(part, 16).ok());
    let mut next = || u16::try_from(parts.next()??).ok();
    Some(HidId {
        bus: next()?,
        vendor: next()?,
        product: next()?,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_the_mouse_id() {
        let uevent = "DRIVER=logitech-hidpp-device\nHID_ID=0005:0000046D:0000B034\nHID_NAME=x\n";
        let model = parse_hid_id(uevent).and_then(supported).unwrap();
        assert_eq!(model.name, "MX Master 3S");
    }

    #[test]
    fn ignores_other_devices() {
        for id in [
            "0003:0000046D:0000B034",
            "0005:0000046D:0000B35B",
            "0005:00000001:0000B034",
        ] {
            assert_eq!(
                parse_hid_id(&format!("HID_ID={id}")).and_then(supported),
                None
            );
        }
    }

    #[test]
    fn rejects_missing_or_malformed_ids() {
        assert_eq!(parse_hid_id("HID_NAME=x\n"), None);
        assert_eq!(parse_hid_id("HID_ID=0005:046D\n"), None);
        assert_eq!(parse_hid_id("HID_ID=0005:zzzz:0001\n"), None);
    }
}
