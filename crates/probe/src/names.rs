//! Italian labels for what the probe prints.

use hidpp::feature::unified_battery::{BatteryInfo, BatteryStatus};

pub fn feature(id: u16) -> &'static str {
    match id {
        0x0001 => "elenco funzioni",
        0x0003 => "informazioni dispositivo",
        0x0005 => "tipo e nome",
        0x0007 => "nome amichevole",
        0x1004 => "batteria",
        0x1814 => "cambio computer",
        0x1815 => "nomi dei computer",
        0x1B04 => "pulsanti",
        0x1D4B => "stato della connessione",
        0x2110 => "SmartShift",
        0x2111 => "SmartShift evoluto",
        0x2121 => "rotella",
        0x2150 => "rotella del pollice",
        0x2201 => "DPI",
        _ => "",
    }
}

pub fn button(cid: u16) -> &'static str {
    match cid {
        0x0050 => "sinistro",
        0x0051 => "destro",
        0x0052 => "rotellina",
        0x0053 => "indietro",
        0x0056 => "avanti",
        0x00C3 => "pollice",
        0x00C4 => "superiore",
        0x00D7 => "gesto virtuale",
        _ => "?",
    }
}

pub fn battery(info: &BatteryInfo, feature_version: u8) -> String {
    let status = match info.status {
        BatteryStatus::Discharging => "in scarica",
        BatteryStatus::Charging => "in carica",
        BatteryStatus::ChargingNearlyFull => "in carica, quasi piena",
        BatteryStatus::Full => "carica completa",
        BatteryStatus::ChargingSlow => "in carica lenta",
        BatteryStatus::InvalidBattery => "batteria non valida",
        BatteryStatus::ThermalError => "errore di temperatura",
        BatteryStatus::ChargingError => "errore di carica",
        _ => "stato sconosciuto",
    };
    let power = info
        .extended(feature_version)
        .external_power
        .map_or("assente".to_owned(), |power| power.raw().to_string());
    format!(
        "{}%, livello {:?}, stato {} ({status}), byte alimentazione esterna {power}",
        info.charging_percentage,
        info.level,
        u8::from(info.status),
    )
}
