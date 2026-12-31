//! Read-only report of what the mouse exposes.

use hidpp::feature::{
    FeatureType, adjustable_dpi::AdjustableDpiFeature, change_host::ChangeHostFeature,
    hires_wheel::HiResWheelFeature, reprog_controls::ReprogControlsFeature,
    smartshift::SmartShiftFeature, thumbwheel::ThumbwheelFeature,
    unified_battery::UnifiedBatteryFeature,
};

use unixlogic_hid::{BoxError, Session};

use crate::names;

const BATTERY: u16 = 0x1004;

pub async fn print(session: &Session) -> Result<(), BoxError> {
    println!(
        "Protocollo {:?}, messaggi corti: {}, lunghi: {}",
        session.device.protocol_version,
        yes_no(session.supports_short()),
        yes_no(session.supports_long()),
    );
    print_features(session);
    // One unreadable feature must not hide the others.
    report("Pulsanti", print_buttons(session).await);
    report("Batteria", print_battery(session).await);
    report("DPI", print_dpi(session).await);
    report("SmartShift", print_smartshift(session).await);
    report("Rotella", print_wheel(session).await);
    report("Rotella del pollice", print_thumbwheel(session).await);
    report("Cambio computer", print_hosts(session).await);
    Ok(())
}

fn report(what: &str, result: Result<(), BoxError>) {
    if let Err(error) = result {
        println!("\n{what}: lettura non riuscita: {error}");
    }
}

fn yes_no(value: bool) -> &'static str {
    if value { "sì" } else { "no" }
}

fn print_features(session: &Session) {
    println!("\nFunzioni ({}):", session.features.len());
    for feature in &session.features {
        let internal = feature
            .kind
            .intersects(FeatureType::HIDDEN | FeatureType::ENGINEERING);
        println!(
            "  indice {:>2}  0x{:04X} v{}  {}{}",
            feature.index,
            feature.id,
            feature.version,
            names::feature(feature.id),
            if internal { "[interna, non usare]" } else { "" },
        );
    }
}

async fn print_buttons(session: &Session) -> Result<(), BoxError> {
    let controls = session
        .feature::<ReprogControlsFeature>()
        .ok_or("funzione assente")?;
    let count = controls.get_count().await?;
    println!("\nPulsanti ({count}):");
    for index in 0..count {
        let info = controls.get_cid_info(index).await?;
        let reporting = controls.get_cid_reporting(info.cid).await?;
        println!(
            "  0x{:04X} {:<15} catturabile: {}, movimenti: {}, opzioni 0x{:04X}; ora catturato: {}, movimenti: {}, persistente: {}",
            info.cid.0,
            names::button(info.cid.0),
            yes_no(info.flags.is_divertable()),
            yes_no(info.flags.supports_raw_xy()),
            info.flags.raw(),
            yes_no(reporting.diverted),
            yes_no(reporting.raw_xy),
            yes_no(reporting.persistently_diverted),
        );
    }
    Ok(())
}

async fn print_battery(session: &Session) -> Result<(), BoxError> {
    let battery = session
        .feature::<UnifiedBatteryFeature>()
        .ok_or("funzione assente")?;
    let version = session.entry(BATTERY).map_or(0, |entry| entry.version);
    let info = battery.get_battery_info().await?;
    println!("\nBatteria: {}", names::battery(&info, version));
    Ok(())
}

async fn print_dpi(session: &Session) -> Result<(), BoxError> {
    let dpi = session
        .feature::<AdjustableDpiFeature>()
        .ok_or("funzione assente")?;
    let sensors = dpi.get_sensor_count().await?;
    let current = dpi.get_sensor_dpi(0).await?;
    let list = dpi.get_sensor_dpi_list(0).await?;
    println!("\nDPI: {current} (sensori: {sensors})");
    if let [first, second, .., last] = list.as_slice() {
        println!("  da {first} a {last}, primo passo {}", second - first);
    }
    Ok(())
}

async fn print_smartshift(session: &Session) -> Result<(), BoxError> {
    let smartshift = session
        .feature::<SmartShiftFeature>()
        .ok_or("funzione 0x2110 assente")?;
    let mode = smartshift.get_ratchet_control_mode().await?;
    println!(
        "\nSmartShift: modalità {:?}, soglia {}, soglia predefinita {}",
        mode.wheel_mode, mode.auto_disengage, mode.auto_disengage_default
    );
    Ok(())
}

async fn print_wheel(session: &Session) -> Result<(), BoxError> {
    let wheel = session
        .feature::<HiResWheelFeature>()
        .ok_or("funzione assente")?;
    let mode = wheel.get_wheel_mode().await?;
    println!(
        "\nRotella: invertita: {}, risoluzione {:?}, destinazione {:?}",
        yes_no(mode.inverted),
        mode.resolution,
        mode.target
    );
    Ok(())
}

async fn print_thumbwheel(session: &Session) -> Result<(), BoxError> {
    let thumbwheel = session
        .feature::<ThumbwheelFeature>()
        .ok_or("funzione assente")?;
    let status = thumbwheel.get_thumbwheel_status().await?;
    println!(
        "\nRotella del pollice: modalità {:?}, invertita: {}",
        status.reporting_mode,
        yes_no(status.direction_inverted)
    );
    Ok(())
}

async fn print_hosts(session: &Session) -> Result<(), BoxError> {
    let hosts = session
        .feature::<ChangeHostFeature>()
        .ok_or("funzione assente")?;
    let info = hosts.get_host_info().await?;
    // Host names (0x1815) are personal data and are never read.
    println!(
        "\nComputer: {} posizioni, attuale {} (contando da 0)",
        info.host_count, info.current_host
    );
    Ok(())
}
