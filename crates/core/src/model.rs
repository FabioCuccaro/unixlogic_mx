//! What is specific to one mouse model. Nothing else in the code should name
//! a product id or a button code.

/// A physical button that can be given an action.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Button {
    /// HID++ control id.
    pub cid: u16,
    /// Name used in the configuration file.
    pub key: &'static str,
    /// Name shown to the user.
    pub label: &'static str,
}

/// A supported mouse.
#[derive(Debug, PartialEq, Eq)]
pub struct Model {
    pub name: &'static str,
    /// Product id over Bluetooth.
    pub bluetooth_product: u16,
    /// Buttons that may be captured. Left and right are never listed, so no
    /// configuration can take them away from the user.
    pub buttons: &'static [Button],
}

impl Model {
    pub fn button(&self, key: &str) -> Option<&'static Button> {
        self.buttons.iter().find(|button| button.key == key)
    }

    pub fn label(&self, cid: u16) -> &'static str {
        self.buttons
            .iter()
            .find(|button| button.cid == cid)
            .map_or("?", |button| button.label)
    }
}

pub const MX_MASTER_3S: Model = Model {
    name: "MX Master 3S",
    bluetooth_product: 0xB034,
    buttons: &[
        Button {
            cid: 0x0052,
            key: "middle",
            label: "rotellina",
        },
        Button {
            cid: 0x00C4,
            key: "top",
            label: "superiore",
        },
        Button {
            cid: 0x0056,
            key: "forward",
            label: "avanti",
        },
        Button {
            cid: 0x0053,
            key: "back",
            label: "indietro",
        },
        Button {
            cid: 0x00C3,
            key: "thumb",
            label: "pollice",
        },
    ],
};

pub const MODELS: &[&Model] = &[&MX_MASTER_3S];

/// The model with this Bluetooth product id.
pub fn by_bluetooth_product(product: u16) -> Option<&'static Model> {
    MODELS
        .iter()
        .copied()
        .find(|model| model.bluetooth_product == product)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn left_and_right_can_never_be_captured() {
        for model in MODELS {
            for button in model.buttons {
                assert!(!matches!(button.cid, 0x0050 | 0x0051), "{}", model.name);
            }
        }
    }
}
