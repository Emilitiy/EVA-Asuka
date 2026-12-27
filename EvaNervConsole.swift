// Copyright (c) 2026 Duang
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).


// @ninebot-theme
// id: eva_nerv_console
// name: EVA 终端
// shortTag: NERV 座舱
// subtitle: 蜂窝底纹 · 档位立绘 · G值曲线
// description: 以 NERV 座舱界面为语言的无框仪表：全屏蜂窝底纹、45° 危险斜纹、琥珀单线描边与切角面板；电量走分段色块，档位收进六边形徽章并按档位切换立绘，中段是机体G值曲线、同步率与蓝绿负载条，驻车时整条危险带横贯全屏。
// author: Duang
// appearance: dark
// brands: all
// screens: all
// tags: scifi, mechanical
// entry: drawEvaConsoleTheme
// nitroEntry: drawEvaNitroEffect
// nitroOpaqueTakeover: true
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// usesGear: true

// MARK: - Community Theme: EVA Console 终端 (pure vector, Spec v3.5 reactive source)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Language: NERV cockpit plates. A full-panel honeycomb field sits under amber single-pixel rules,
// every container is a chamfered polygon instead of a card, all meters are discrete segments, and
// hazard stripes are reserved for state changes (parked / redline).
//
// Adaptation: the hero band is split into three hero-relative zones (battery / speed / output).
// Zones collapse in this order as usable width shrinks — left battery block fades out first when the
// map docks, the ghost watermark drops on compact panels, labels shorten to a single CN token, and
// the deck's fourth cell swaps 極速 for 電量 whenever the battery block is hidden.

// MARK: - palette

private func evaAmber() -> DashColor { return rgba(232.0, 137.0, 42.0) }
private func evaHazard() -> DashColor { return rgba(242.0, 185.0, 48.0) }
private func evaGreen() -> DashColor { return rgba(139.0, 224.0, 60.0) }
private func evaRed() -> DashColor { return rgba(214.0, 50.0, 60.0) }
private func evaPurple() -> DashColor { return rgba(142.0, 99.0, 200.0) }
private func evaBlue() -> DashColor { return rgba(70.0, 179.0, 230.0) }

private func makeEvaPalette() -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(11.0, 5.0, 12.0),
        surfaceFill: rgba(26.0, 13.0, 24.0),
        surfaceStroke: rgba(232.0, 137.0, 42.0, 0.55),
        trackFill: rgba(232.0, 137.0, 42.0, 0.18),
        textPrimary: rgba(244.0, 237.0, 228.0),
        textSecondary: rgba(201.0, 174.0, 134.0),
        textMuted: rgba(138.0, 116.0, 96.0),
        accentPrimary: rgba(232.0, 137.0, 42.0),
        accentSecondary: rgba(139.0, 224.0, 60.0),
        accentWarn: rgba(242.0, 185.0, 48.0),
        accentDanger: rgba(214.0, 50.0, 60.0),
        accentRegen: rgba(142.0, 99.0, 200.0)
    )
}

// MARK: - primitives

/// Regular hexagon (pointy-top) used for the honeycomb field and the gear emblem.
private func evaHexPath(_ cx: Double, _ cy: Double, _ r: Double) -> DashPath {
    let p = DashPath()
    var i = 0
    while i < 6 {
        let a = (60.0 * toDouble(i) - 30.0) * DASH_PI / 180.0
        let px = cx + r * dCos(a)
        let py = cy + r * dSin(a)
        if i == 0 {
            p.moveTo(px, py)
        } else {
            p.lineTo(px, py)
        }
        i += 1
    }
    p.close()
    return p
}

/// Rect with the two outer corners sliced off, matching the reference plate silhouette.
private func evaPlatePath(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ cut: Double) -> DashPath {
    let p = DashPath()
    p.moveTo(x + cut, y)
    p.lineTo(x + w - cut, y)
    p.lineTo(x + w, y + cut)
    p.lineTo(x + w, y + h - cut * 0.6)
    p.lineTo(x + w - cut * 0.6, y + h)
    p.lineTo(x + cut, y + h)
    p.lineTo(x, y + h - cut)
    p.lineTo(x, y + cut)
    p.close()
    return p
}

/// Discrete block meter. `frac` drives how many blocks are lit; no continuous bars anywhere.
private func evaSegments(
    canvas: DashCanvas,
    m: DashScaleMetrics,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    count: Int,
    frac: Double,
    onCol: DashColor,
    offCol: DashColor,
    alpha: Double
) {
    let gap = mPx(m, 2.0)
    let cw = (w - gap * toDouble(count - 1)) / toDouble(count)
    let lit = roundInt(dClamp(frac, 0.0, 1.0) * toDouble(count))
    var i = 0
    while i < count {
        let sx = x + (cw + gap) * toDouble(i)
        let col = i < lit ? onCol : offCol
        canvas.fillRect(rect: DashRect(x: sx, y: y, width: cw, height: h), color: withAlpha(col, alpha))
        i += 1
    }
}

/// 45° hazard band. Stripes are drawn as butt-capped diagonals so a full-width band costs one line each.
/// `cut > 0` trims the four corners into a chamfered trapezoid (clipped so stripes stay inside the outline).
private func evaHazardBand(
    canvas: DashCanvas,
    m: DashScaleMetrics,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    alpha: Double,
    slide: Double = 0.0,
    stripeCol: DashColor? = nil,
    cut: Double = 0.0,
    fillBase: Bool = true
) {
    let sc = stripeCol ?? evaHazard()
    let chamfer = cut > 0.001 ? dMin(dMin(cut, w * 0.5), h * 0.5) : 0.0
    if chamfer > 0.0 {
        canvas.save()
        canvas.clipPath(path: evaPlatePath(x, y, w, h, chamfer), evenOdd: false)
    }
    if fillBase {
        canvas.fillRect(rect: DashRect(x: x, y: y, width: w, height: h), color: withAlpha(rgba(9.0, 4.0, 7.0), 0.94 * alpha))
    }
    let pitch = dMax(7.0, h * 0.46)
    let stripe = dMax(2.5, h * 0.20)
    var sx = x - 2.0 * h + slide
    while sx < x + w + 2.0 * h {
        canvas.drawLine(
            x1: sx, y1: y + h,
            x2: sx + h, y2: y,
            color: withAlpha(sc, 0.88 * alpha),
            width: stripe,
            cap: DashLineCap.butt
        )
        sx = sx + pitch
    }
    if chamfer > 0.0 {
        canvas.restore()
    }
}

// MARK: - backdrop

/// Parked detection shared by the badge and the backdrop.
private func evaParkLocked(_ ctx: DashThemeContext) -> Bool {
    let s = ctx.s
    return s.vehicleMainPowerOn == false && s.speedKmh < 0.5 && (s.bleConnected || ctx.signals.hasVehicleGear)
}

// MARK: - parked takeover timeline

/// Themes are stateless render functions, so the parked banner needs one small latch to remember
/// where it is in its own timeline. Render calls are serialised on the render queue, so the class
/// instance can be shared across frames without any locking: FluxVM keeps class instances as live
/// references, which is what makes the timeline survive between renders.
private final class EvaParkTimeline {
    var presence: Double = 0.0   // 0 = fully hidden, 1 = fully deployed
    var elapsed: Double = 0.0    // seconds since the banner started deploying
    var latched: Bool = false    // park request held across the BLE drop that follows a stand-down
    var trickleSince: Double = -1.0  // clock time when the 10-150 W trickle began, -1 = not in it
    var trickleHeld: Bool = false    // the three-second window already passed; no re-arming until the wheel turns
}

private let evaParkTimeline = EvaParkTimeline()

/// FluxVM exposes no clock and no `Date`, so ambient motion (the sync gauge breathing) needs a
/// monotonic second counter of its own. It is advanced exactly once per rendered frame from the top
/// of the entry function; every other function reads it, so no frame double-counts.
private final class EvaClock {
    var seconds: Double = 0.0
}

private let evaClock = EvaClock()

/// Latched last-known values for the two readouts the BLE profile clears on radio silence:
/// `powerWatts` is dropped after 3 s and `batteryPercent` after 15 s without an update. Without a
/// latch the power figure vanishes and the battery block blinks to `--` whenever the controller or
/// BMS goes quiet for a poll cycle, which reads as "the theme can't read my data". Same
/// shared-reference contract as `EvaParkTimeline`.
private final class EvaDataHold {
    var pct: Double = -1.0
}

private let evaDataHold = EvaDataHold()

/// Heuristic charger detector: the BLE profile never reports a dedicated charge flag, so charging is
/// inferred from the standstill signature — speed ~0, power ~0, and the pack percentage climbing at
/// least 1% off the start reading. Latched once earned so a full pack keeps the "charge complete"
/// banner even though the percent stops climbing at 100%.
private final class EvaChargeDetect {
    var active: Bool = false
    var rising: Bool = false
    var risePct: Double = -1.0
}

private let evaChargeDetect = EvaChargeDetect()

private func evaChargeDetectUpdate(
    _ s: TelemetrySnapshot,
    pct: Int,
    pctFresh: Bool
) -> Bool {
    let cd = evaChargeDetect
    var watts = 0.0
    var hasWatts = false
    if let live = s.vehiclePowerWatts {
        watts = live
        hasWatts = true
    }
    let stationary = s.speedKmh < 0.5 && hasWatts && dAbs(watts) <= 5.0 && pctFresh && pct > 0

    // Latched: only riding or drawing real current drops it. A full pack keeps the banner.
    if cd.active {
        if s.speedKmh >= 0.5 || (hasWatts && dAbs(watts) > 5.0) {
            cd.active = false
            cd.rising = false
            cd.risePct = -1.0
        } else if pct < cd.risePct - 1.0 && pct < 100 {
            cd.active = false
            cd.rising = false
            cd.risePct = -1.0
        }
        return cd.active
    }

    if !stationary {
        cd.rising = false
        cd.risePct = -1.0
        return false
    }

    if !cd.rising {
        cd.rising = true
        cd.risePct = toDouble(pct)
        return false
    }
    // Pack draining resets the trend instead of counting as charging.
    if toDouble(pct) < cd.risePct - 1.0 {
        cd.risePct = toDouble(pct)
        return false
    }
    // Climbed at least one percent off the start reading -> charging.
    if toDouble(pct) >= cd.risePct + 1.0 {
        cd.active = true
    }
    return cd.active
}

private func evaChargingActive() -> Bool {
    return evaChargeDetect.active
}

/// One-shot AT-field sweep across the speed readout, fired whenever the plate changes pilot.
/// Without it the portrait and the digits are two unrelated layers stacked on each other: the figure
/// swaps with a cross-fade and the speed number just keeps ticking, so nothing connects them.
/// `phase` runs 0 → 1 over 0.42 s; `armed` re-latches once the swap settles so each shift fires once.
private final class EvaSpeedSweep {
    var phase: Double = 1.0
    var armed: Bool = true
    var lastPresence: Double = 0.0
}

private let evaSpeedSweep = EvaSpeedSweep()

/// Two triggers, because the pilot appears for two different reasons: a gear shift swaps portraits
/// while she is already on screen, and coming to a stop brings her in from nothing. Both should drag
/// the speed readout along, so the sweep fires on either edge and re-arms once the plate is static.
private func evaSpeedSweepTick(dt: Double, swapProgress: Double, presence: Double) {
    let st = evaSpeedSweep
    let entering = presence > 0.02 && st.lastPresence <= 0.02
    let swapping = swapProgress < 0.999
    if swapping || entering {
        if st.armed {
            st.phase = 0.0
            st.armed = false
        }
    } else {
        st.armed = true
    }
    st.lastPresence = presence
    st.phase = dClamp(st.phase + dClamp(dt, 0.0, 0.12) / 0.42, 0.0, 1.0)
}

private func evaClockTick(dt: Double) {
    evaClock.seconds = dRem(evaClock.seconds + dClamp(dt, 0.0, 0.12), 3600.0)
}

private func evaClockNow() -> Double {
    return evaClock.seconds
}

/// True when the bike reports itself powered off while standing still.
///
/// Deliberately looser than `evaParkLocked`: that one refuses to fire without a live BLE link, but a
/// deployed stand kills vehicle power and the link drops a moment later, so requiring `bleConnected`
/// would suppress the banner at the exact moment it should appear. The speed gate is 2.5 km/h instead
/// of 0.5 to ride out the idle drift (0.5-1.5 km/h) these controllers report at a standstill.
/// Second path covers controllers that never report the lock bit: 0 km/h with zero current draw.
private func evaParkRequest(_ s: TelemetrySnapshot) -> Bool {
    // Reported power-off: the controller advertises the lock bit, so this is the reliable signature.
    if s.vehicleMainPowerOn == false && s.speedKmh < 2.5 {
        return true
    }
    // Silent power-off: some controllers never expose 0x01:0xB2 and leave the flag nil, so a reported
    // shut-down never arrives. A dead stop drawing nothing is the same state seen from outside. Note
    // this deliberately overlaps "idling at a red light" — the latch in `evaParkDeploy` throws the
    // request away on the same frame while `vehicleMainPowerOn` is still true, so only a bike that is
    // both stopped and not reporting power keeps the banner.
    var hasWatts = false
    var watts = 0.0
    if let live = s.vehiclePowerWatts {
        watts = live
        hasWatts = true
    }
    return s.speedKmh < 0.5 && hasWatts && dAbs(watts) < 5.0
}

/// Second standstill signature: H-style parking. The controller stays powered but holds the wheel
/// still while drawing a steady trickle (30-150 W) for itself; a rolling bike cannot sustain that
/// for three seconds, and a sleeping bike reports nothing at all. Driven by the local second counter,
/// since FluxVM offers no wall clock.
private func evaParkTrickle(_ s: TelemetrySnapshot, now: Double) -> Bool {
    let tl = evaParkTimeline

    // Once the three-second window has been earned, it is not re-earned. The controller's own draw
    // wanders in and out of the band while it idles (a BMS poll, a light, a relay), so re-arming on
    // every excursion meant the banner blinked off and then waited another three seconds to come
    // back. Now the confirmation is one-shot: it stays until the wheel actually turns.
    if tl.trickleHeld {
        if s.speedKmh > 3.5 {
            tl.trickleHeld = false
            tl.trickleSince = -1.0
            return false
        }
        return true
    }

    var watts = -1.0
    if let live = s.vehiclePowerWatts { watts = live }
    let candidate = s.speedKmh < 1.0 && watts >= 30.0 && watts <= 150.0
    if !candidate {
        tl.trickleSince = -1.0
        return false
    }
    if tl.trickleSince < 0.0 || now < tl.trickleSince {
        tl.trickleSince = now
        return false
    }
    if (now - tl.trickleSince) >= 3.0 {
        tl.trickleHeld = true
        return true
    }
    return false
}

/// Advances the parked banner and returns just the presence, 0…1.
///
/// FluxVM has no wall clock and no tuple returns, so the frame delta comes in as `dt` and the
/// elapsed time is read back with `evaParkElapsed()`. On the frame the timeline has to snap
/// (`ctx.fx.didSnap`, which happens when BLE drops or the frame gap exceeds two seconds) the caller
/// passes `dt = 0` and `snap = true`, and the banner jumps straight to its settled state instead of
/// freezing half-deployed — a flung-out stand kills the link, so that is the common case.
private func evaParkDeploy(locked: Bool, poweredOn: Bool?, speedKmh: Double, trickle: Bool, dt: Double, snap: Bool) -> Double {
    let tl = evaParkTimeline
    let step = dClamp(dt, 0.0, 0.12)

    // Latch: power-off wipes `vehicleMainPowerOn` and the gear cache within seconds (BLE disconnects),
    // so re-deriving the request every frame would drop the banner mid-animation. Hold it until the
    // bike is demonstrably powered on again or actually rolling.
    if locked { tl.latched = true }
    // A powered bike normally clears the latch, but the H-style signature keeps power on while
    // parked, so a live trickle has to hold it.
    if speedKmh > 3.5 { tl.latched = false }
    if poweredOn == true && !trickle { tl.latched = false }

    if snap {
        tl.presence = tl.latched ? 1.0 : 0.0
        tl.elapsed = tl.latched ? 1.0 : 0.0
        return tl.presence
    }

    let target = tl.latched ? 1.0 : 0.0
    // Slightly slower on the way out so the release still reads as a deliberate retraction.
    let tau = tl.latched ? 0.075 : 0.125
    let a = 1.0 - dExp(-step / tau)
    tl.presence += (target - tl.presence) * a

    if tl.latched {
        tl.elapsed = dMin(tl.elapsed + step, 8.0)
    } else {
        tl.elapsed = 0.0
        if tl.presence < 0.004 { tl.presence = 0.0 }
    }

    if tl.presence > 0.999 { tl.presence = 1.0 }
    return tl.presence
}

/// Seconds into the deploy timeline, for the staged reveals that read off it.
private func evaParkElapsed() -> Double {
    return evaParkTimeline.elapsed
}

/// Square root for the honeycomb ripple. FluxVM ships no `squareRoot()` and no `pow`, so this seeds
/// with a doubling scan and finishes with six Newton steps: exact to well under a pixel, and it only
/// runs on the two or three distance checks each frame.
private func evaSqrt(_ x: Double) -> Double {
    if x <= 0.0 {
        return 0.0
    }
    var g = 1.0
    var steps = 0
    while g * g < x && steps < 40 {
        g = g * 2.0
        steps = steps + 1
    }
    var i = 0
    while i < 6 {
        g = 0.5 * (g + x / g)
        i = i + 1
    }
    return g
}

/// `0 → 1` decelerating ramp; cheaper and steadier than a spring for short UI beats.
private func evaEaseOutCubic(_ x: Double) -> Double {
    let k = 1.0 - dClamp(x, 0.0, 1.0)
    return 1.0 - k * k * k
}

/// Normalised progress of a stage that starts at `start` and lasts `len` seconds.
private func evaStage(_ t: Double, _ start: Double, _ len: Double) -> Double {
    return dClamp((t - start) / dMax(0.001, len), 0.0, 1.0)
}

/// Backdrop reads the same gear hue, so badge and ambient light can never drift apart.
private func evaBackdropTint(_ label: String) -> DashColor {
    if strLen(label) == 0 {
        return evaAmber()
    }
    return evaGearHue(label)
}

private func evaBackdropLabel(_ ctx: DashThemeContext) -> String {
    // A reported gear always wins: H must never be swallowed by the inferred P.
    if strLen(ctx.fx.activeGearLabel) > 0 {
        return evaNormalizeGear(ctx.fx.activeGearLabel)
    }
    if evaParkLocked(ctx) {
        return "P"
    }
    return evaNormalizeGear(ctx.effectiveGear.label)
}

private func drawEvaBackdrop(canvas: DashCanvas, ctx: DashThemeContext) {
    let sp = ctx.screen
    let m = ctx.metrics

    // Gear drives the plate hue. No gear signal at all leaves the original warm plate untouched,
    // so bikes without gear reporting look exactly as before.
    let label = evaBackdropLabel(ctx)
    let tint = evaBackdropTint(label)
    let isParkGear = label == "P" || label == "H"
    let tintMix = isParkGear ? 1.0 : dClamp(ctx.fx.gearMix, 0.0, 1.0)
    let pulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)

    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height),
        x1: 0.0, y1: 0.0, x2: 0.0, y2: sp.height,
        colors: [
            mixColor(rgba(9.0, 4.0, 10.0), tint, 0.02 * tintMix),
            mixColor(rgba(19.0, 9.0, 18.0), tint, 0.20 * tintMix),
            mixColor(rgba(28.0, 12.0, 22.0), tint, 0.15 * tintMix),
            mixColor(rgba(9.0, 4.0, 9.0), tint, 0.02 * tintMix)
        ],
        locations: [0.0, 0.42, 0.74, 1.0]
    )

    // Core glow follows the gear tint instead of a fixed ember.
    canvas.drawRadialGlow(
        cx: sp.width * 0.42, cy: sp.height * 0.33, radius: sp.width * 0.36,
        innerColor: withAlpha(mixColor(rgba(120.0, 52.0, 30.0), tint, tintMix), 0.10),
        outerColor: rgba(0.0, 0.0, 0.0, 0.0)
    )

    // One-shot bloom on each gear change, so the hue swap reads as a shift rather than a glitch.
    if pulse > 0.01 {
        canvas.drawRadialGlow(
            cx: sp.width * 0.42, cy: sp.height * 0.33, radius: sp.width * 0.66,
            innerColor: withAlpha(tint, 0.26 * pulse),
            outerColor: rgba(0.0, 0.0, 0.0, 0.0)
        )
    }

    // Honeycomb field: identity stays amber on purpose - only the plate and glow follow the gear.
    let r = mPx(m, 42.0)
    let dx = r * 1.7320508
    let dy = r * 1.5
    let lineW = mLine(m, 1.0)
    // Cell corner offsets, precomputed once. A flat-top hexagon is always built from the same six
    // angles (-30/30/90/150/210/270 degrees), so the lattice needs no trigonometry at all: about
    // 1200 sin/cos calls per frame came out of here.
    let hx = r * 0.8660254
    let hy = r * 0.5
    // Shift wave: on a gear change a ring of lit cells sweeps outward from the plate centre, so the
    // entire panel reacts instead of only the badge. Only that sub-second window needs per-cell
    // shading. The rest of the time every cell shares one alpha, so the whole lattice is emitted as
    // a single path and stroked once instead of ~100 separate strokes per frame.
    if pulse > 0.02 {
        let waveCx = sp.width * 0.5
        let waveCy = sp.height * 0.5
        let waveMax = evaSqrt(waveCx * waveCx + waveCy * waveCy)
        let waveFront = (1.0 - pulse) * waveMax * 1.12
        let waveBand = r * 1.9
        var row = 0
        var cy = -r * 0.6
        while cy < sp.height + r {
            var cx = -r
            if row % 2 == 1 {
                cx = cx + dx * 0.5
            }
            while cx < sp.width + dx {
                let ex = cx - waveCx
                let ey = cy - waveCy
                let dist = evaSqrt(ex * ex + ey * ey)
                let near = dClamp(1.0 - dAbs(dist - waveFront) / waveBand, 0.0, 1.0)
                canvas.strokePath(
                    path: evaHexPath(cx, cy, r),
                    color: rgba(232.0, 137.0, 42.0, 0.075 + near * 0.85 * pulse),
                    lineWidth: lineW,
                    cap: DashLineCap.butt,
                    join: DashLineJoin.miter,
                    dash: nil
                )
                cx = cx + dx
            }
            row = row + 1
            cy = cy + dy
        }
    } else {
        let mesh = DashPath()
        var row = 0
        var cy = -r * 0.6
        while cy < sp.height + r {
            var cx = -r
            if row % 2 == 1 {
                cx = cx + dx * 0.5
            }
            while cx < sp.width + dx {
                mesh.moveTo(cx + hx, cy - hy)
                mesh.lineTo(cx + hx, cy + hy)
                mesh.lineTo(cx, cy + r)
                mesh.lineTo(cx - hx, cy + hy)
                mesh.lineTo(cx - hx, cy - hy)
                mesh.lineTo(cx, cy - r)
                mesh.close()
                cx = cx + dx
            }
            row = row + 1
            cy = cy + dy
        }
        canvas.strokePath(
            path: mesh,
            color: rgba(232.0, 137.0, 42.0, 0.075),
            lineWidth: lineW,
            cap: DashLineCap.butt,
            join: DashLineJoin.miter,
            dash: nil
        )
    }

    // Near-far falloff: a whisper of cool light behind the pilot lifts the centre of the mesh, so the
    // honeycomb reads close there and sinks toward the bezel.
    canvas.drawRadialGlow(
        cx: sp.width * 0.5, cy: sp.height * 0.45, radius: sp.width * 0.34,
        innerColor: rgba(158.0, 196.0, 255.0, 0.05),
        outerColor: rgba(0.0, 0.0, 0.0, 0.0)
    )

    // Horizontal scan band on the same pulse: sweeps top to bottom while the ring expands.
    if pulse > 0.02 {
        let scanCol = mixColor(tint, rgba(255.0, 255.0, 255.0), 0.45)
        let bandY = (1.0 - pulse) * sp.height
        let bandH = mHy(m, 72.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: bandY - bandH * 0.5, width: sp.width, height: bandH),
            x1: 0.0, y1: bandY - bandH * 0.5, x2: 0.0, y2: bandY + bandH * 0.5,
            colors: [
                withAlpha(scanCol, 0.0),
                withAlpha(scanCol, 0.22 * pulse),
                withAlpha(scanCol, 0.0)
            ],
            locations: [0.0, 0.5, 1.0]
        )
    }

    // Pilot overlay: only at a standstill, and never in park. Both park gears (P, H) keep her off
    // the plate; 4.3" drops her because there is no room behind the readings.
    if sp.width >= 700.0 {
        let figA = evaFigureDeploy(
            name: evaFigureName(label),
            showable: !isParkGear,
            speedKmh: ctx.s.speedKmh,
            dt: ctx.fx.dt,
            snap: ctx.fx.didSnap
        )
        let figCur = evaFigureCurrent()
        let figPrev = evaFigurePrevious()
        let figSwap = evaFigureSwap()
        if figA > 0.004 && strLen(figCur) > 0 {
            let figHC = sp.height * evaFigureHeight(figCur)
            let figWC = figHC * evaFigureAspect(figCur)
            let figCx = sp.width * 0.5
            // Rises into place on entry and settles back down on exit; never a hard cut.
            let figCy = sp.height * evaFigureCenterY(figCur) + (1.0 - evaEaseOutCubic(figA)) * mHy(m, 10.0)
            let enterScale = 0.945 + 0.055 * evaEaseOutCubic(figA)
            let swapEase = evaEaseOutCubic(figSwap)
            let lift = mHy(m, 12.0)
            let swapping = figSwap < 1.0 && strLen(figPrev) > 0

            // Outgoing unit drifts up and dissolves, keeping its own frame so it never jumps shape.
            if swapping {
                let figHP = sp.height * evaFigureHeight(figPrev)
                let figWP = figHP * evaFigureAspect(figPrev)
                let prevCy = sp.height * evaFigureCenterY(figPrev) + (1.0 - evaEaseOutCubic(figA)) * mHy(m, 10.0)
                canvas.drawImage(
                    name: figPrev,
                    cx: figCx,
                    cy: prevCy - lift * swapEase,
                    width: figWP,
                    height: figHP,
                    anchorX: 0.5,
                    anchorY: 0.5,
                    rotationDeg: 0.0,
                    scaleX: enterScale * (1.0 - 0.02 * swapEase),
                    scaleY: enterScale * (1.0 - 0.02 * swapEase),
                    alpha: figA * (1.0 - swapEase),
                    additive: false
                )
            }

            // Incoming unit rises from just below and settles at full size.
            let incomingA = swapping ? figA * swapEase : figA
            if incomingA > 0.004 {
                let incomingScale = enterScale * (0.962 + 0.038 * swapEase)
                canvas.drawImage(
                    name: figCur,
                    cx: figCx,
                    cy: figCy + lift * (1.0 - swapEase),
                    width: figWC,
                    height: figHC,
                    anchorX: 0.5,
                    anchorY: 0.5,
                    rotationDeg: 0.0,
                    scaleX: incomingScale,
                    scaleY: incomingScale,
                    alpha: incomingA,
                    additive: false
                )
            }
        }
    }

    // Vignette to sink the panel edges, as on the reference plate.
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: sp.height * 0.72, width: sp.width, height: sp.height * 0.28),
        x1: 0.0, y1: sp.height * 0.72, x2: 0.0, y2: sp.height,
        colors: [rgba(6.0, 2.0, 6.0, 0.0), rgba(6.0, 2.0, 6.0, 0.85)],
        locations: [0.0, 1.0]
    )
}

// MARK: - hero zones

private func drawEvaBattery(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    x: Double,
    y: Double,
    w: Double,
    alpha: Double
) {
    if alpha <= 0.02 {
        return
    }
    let m = ctx.metrics
    let b = ctx.battery
    let amber = evaAmber()
    let charging = evaChargingActive()
    let t = evaClockNow()
    let chargeBreath = 0.72 + 0.28 * dSin(t * 2.2)
    // Bound explicitly: FluxVM has no force unwrap. A latched value is prefixed with "~" so a held
    // reading is never mistaken for a live one.
    var pct = 0
    var pctFresh = false
    if let bp = b.percent {
        pct = bp
        pctFresh = true
        evaDataHold.pct = toDouble(bp)
    }
    if !pctFresh {
        if evaDataHold.pct >= 0.0 {
            pct = roundInt(evaDataHold.pct)
        }
    }
    let pctFrac = dClamp(toDouble(pct) / 100.0, 0.0, 1.0)
    let full = pct >= 100
    let chargingActive = charging && !full

    canvas.drawText(
        text: m.isCompactScreen ? "INTERNAL" : "INTERNAL BATTERY",
        x: x, y: y,
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, 0.92 * alpha),
        align: DashTextAlign.left,
        kern: 1.3
    )
    // Charging state swaps the endurance placeholder for a green CHARGING marker; the cell strip
    // below breathes green while the pack is being topped up. A full pack drops the marker back.
    if chargingActive {
        canvas.drawText(
            text: "CHARGING",
            x: x, y: y + mHy(m, 13.0),
            size: mSp(m, 8.5),
            weight: DashFontWeight.bold,
            color: withAlpha(evaGreen(), chargeBreath * alpha),
            align: DashTextAlign.left,
            kern: 1.6,
            monoDigits: true
        )
    } else {
        // The internal cell's remaining endurance is the original plate's own read-out. The vehicle
        // never reports it, so the field is drawn as a live-looking placeholder rather than faked.
        canvas.drawText(
            text: "EST. REMAIN --:--",
            x: x, y: y + mHy(m, 13.0),
            size: mSp(m, 8.0),
            weight: DashFontWeight.bold,
            color: withAlpha(evaAmber(), 0.58 * alpha),
            align: DashTextAlign.left,
            kern: 0.6,
            monoDigits: true
        )
    }

    var numText = "--"
    if pctFresh {
        numText = "\(pct)"
    }
    if !pctFresh && evaDataHold.pct >= 0.0 {
        numText = "~\(pct)"
    }
    let numSz = mSp(m, 44.0)
    canvas.drawText(
        text: numText,
        x: x, y: y + mHy(m, 44.0),
        size: numSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(amber, alpha),
        align: DashTextAlign.left,
        monoDigits: true,
        glowColor: withAlpha(amber, 0.22 * alpha)
    )
    canvas.drawText(
        text: "%",
        x: x + toDouble(strLen(numText)) * numSz * 0.62 + mPx(m, 2.0),
        y: y + mHy(m, 50.0),
        size: mSp(m, 16.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(amber, 0.85 * alpha),
        align: DashTextAlign.left
    )

    // 0% or no battery reading: the cell strip is replaced by the infinity limiter mark, matching
    // the sync watch. The big % number is left untouched on purpose.
    let batUnknown = !pctFresh && evaDataHold.pct < 0.0
    let batEmpty = (pctFresh || evaDataHold.pct >= 0.0) && pct == 0
    let batInf = batUnknown || batEmpty
    if batInf {
        canvas.drawText(
            text: "∞",
            x: x, y: y + mHy(m, 65.0),
            size: mSp(m, 16.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(evaHazard(), alpha),
            align: DashTextAlign.left,
            glowColor: withAlpha(evaHazard(), 0.22 * alpha)
        )
    } else {
        let barCol = charging ? evaGreen() : (pct <= 20 ? evaRed() : evaGreen())
        evaSegments(
            canvas: canvas, m: m,
            x: x, y: y + mHy(m, 70.0),
            w: w, h: mHy(m, 9.0),
            count: 12, frac: pctFrac,
            onCol: barCol, offCol: rgba(232.0, 137.0, 42.0, 0.16),
            alpha: chargingActive ? alpha * chargeBreath : alpha
        )
    }

    let rangeText = evaRangeText(ctx: ctx)
    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: rangeText,
        x: x, y: y + mHy(m, 92.0),
        size: mSp(m, 11.5),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSecondary, 0.95 * alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)

    if !m.isCompactScreen {
        // FluxVM has no force unwrap, so the optional is bound explicitly.
        var volt = ""
        if let volts = b.voltageVolts {
            volt = "\(fmt1(volts)) V"
        }
        if strLen(volt) > 0 {
            canvas.drawText(
                text: volt,
                x: x, y: y + mHy(m, 110.0),
                size: mSp(m, 10.0),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textMuted, 0.85 * alpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        }
    }
}

private func evaRangeText(ctx: DashThemeContext) -> String {
    // Bound explicitly: FluxVM has no force unwrap.
    if let r = ctx.s.vehicleRangeKm {
        return "續航 \(fmt1(r)) km"
    }
    return "續航 -- km"
}

private func drawEvaSpeed(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    cx: Double,
    cy: Double,
    size: Double,
    ghost: Bool,
    alpha: Double,
    sweep: Double
) {
    let s = ctx.s
    let m = ctx.metrics
    let speedText = "\(iMax(0, roundInt(s.speedKmh)))"

    // AT-field interference, not a scan line: on a pilot change the speed block opens three
    // staggered hexagonal field rings outward from the digits, and the readout drops signal twice
    // on the wavefronts before reconnecting. The hexagon is the AT field's own motif and a
    // square-wave dropout is how an EVA terminal loses sync - a travelling light bar was just a bar.
    let sweepA = dClamp(1.0 - sweep, 0.0, 1.0)
    let textW = toDouble(strLen(speedText)) * size * 0.62

    // Square-wave gate over the first two thirds: the digits cut out and snap back, they do not dim.
    var dropping = false
    if sweep > 0.04 && sweep < 0.72 {
        let sq = dRem(sweep * 11.0, 2.0)
        if sq > 1.0 {
            dropping = true
        }
    }
    let jitter = dSin(sweep * 31.0) * 1.8 * sweepA
    let digCx = cx + jitter

    // Mecha readout: Chakra Petch (DashFontDesign.mecha) with a slight forward lean reads as
    // a cockpit instrument panel instead of a rounded system font.
    canvas.setFontDesign(design: DashFontDesign.mecha)

    if ghost {
        canvas.drawText(
            text: speedText,
            x: digCx - mPx(m, 7.0), y: cy - mPx(m, 7.0),
            size: size * 1.02,
            weight: DashFontWeight.heavy,
            color: rgba(244.0, 237.0, 228.0, 0.045 * alpha),
            align: DashTextAlign.center,
            monoDigits: true,
            skew: 0.055,
            kern: -1.0
        )
    }

    // Amber after-image, pushed right of the live glyphs so the readout looks like it is being
    // re-written rather than merely lit up.
    if sweepA > 0.02 {
        canvas.drawText(
            text: speedText,
            x: digCx + 3.6 * sweepA, y: cy,
            size: size,
            weight: DashFontWeight.heavy,
            color: rgba(242.0, 185.0, 48.0, 0.30 * sweepA * alpha),
            align: DashTextAlign.center,
            monoDigits: true,
            skew: 0.055,
            kern: -1.0
        )
    }

    canvas.drawText(
        text: speedText,
        x: digCx, y: cy,
        size: size,
        weight: DashFontWeight.heavy,
        color: dropping ? rgba(242.0, 185.0, 48.0, alpha * 0.70) : rgba(244.0, 237.0, 228.0, alpha),
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: rgba(232.0, 137.0, 42.0, 0.16 * alpha),
        skew: 0.055,
        kern: -1.0
    )

    canvas.setFontDesign(design: DashFontDesign.standard)

    canvas.drawText(
        text: ctx.metrics.isCompactScreen ? "KM/H" : "KM/H  時速",
        x: cx, y: cy + size * 0.44,
        size: mSp(ctx.metrics, 11.0),
        weight: DashFontWeight.bold,
        color: withAlpha(evaAmber(), 0.88 * alpha * (1.0 - 0.45 * sweepA)),
        align: DashTextAlign.center,
        kern: 1.2
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // AT-field rings: three hexagons open outward from the digits, each lagging the one before and
    // fading as it grows. They share the readout's centre, so the field reads as projected onto the
    // speed block instead of washing over the whole panel.
    if sweepA > 0.02 {
        for k in 0..<3 {
            let lag = toDouble(k) * 0.18
            let raw = dClamp((sweep - lag) / 0.68, 0.0, 1.0)
            if raw > 0.02 && raw < 0.985 {
                canvas.strokePath(
                    path: evaHexPath(cx, cy, size * (0.26 + 0.40 * raw)),
                    color: rgba(242.0, 185.0, 48.0, 0.88 * (1.0 - raw) * alpha),
                    lineWidth: mLine(m, 2.0),
                    cap: DashLineCap.butt,
                    join: DashLineJoin.miter,
                    dash: nil
                )
            }
        }
    }

    // Terminal corner marks: they snap in while the field is open and frame the value the way a
    // MAGI window brackets a channel it is recomputing.
    if sweepA > 0.02 {
        let bx = textW * 0.5 + mWx(m, 10.0)
        let byT = cy - size * 0.40
        let byB = cy + size * 0.27
        let arm = mWx(m, 13.0)
        let cA = rgba(242.0, 185.0, 48.0, 0.95 * sweepA * alpha)
        let lw = mPx(m, 2.0)
        canvas.drawLine(x1: cx - bx, y1: byT, x2: cx - bx + arm, y2: byT, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx - bx, y1: byT, x2: cx - bx, y2: byT + arm, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx + bx, y1: byT, x2: cx + bx - arm, y2: byT, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx + bx, y1: byT, x2: cx + bx, y2: byT + arm, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx - bx, y1: byB, x2: cx - bx + arm, y2: byB, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx - bx, y1: byB, x2: cx - bx, y2: byB - arm, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx + bx, y1: byB, x2: cx + bx - arm, y2: byB, color: cA, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: cx + bx, y1: byB, x2: cx + bx, y2: byB - arm, color: cA, width: lw, cap: DashLineCap.butt)
    }
}

private func drawEvaOutput(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    rightX: Double,
    topY: Double,
    alpha: Double
) {
    if alpha <= 0.02 {
        return
    }
    let m = ctx.metrics
    let pm = dClamp(ctx.fx.powerMix, 0.0, 1.0)

    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: "輸出 POWER",
        x: rightX, y: topY,
        size: mSp(m, 10.5),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, 0.92 * alpha),
        align: DashTextAlign.right
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // The BLE profile clears `vehiclePowerWatts` after 3 s without an update, which used to drive
    // `powerMix` to zero and hand this whole zone to the G readout — on a real bike that reads as
    // the power figure randomly disappearing. Keep showing the last non-zero reading while the link
    // is up, and only fall through to G when there is no cached value either (a genuine 0 W idle
    // still lands here, because a live 0 updates the cache and clears the hold).
    let heldWatts = ctx.fx.lastValidPowerWatts
    let holdPower = dAbs(heldWatts) > 1.0 && ctx.s.bleConnected
    let showPower = pm > 0.02 || holdPower
    let powerAlpha = pm > 0.02 ? pm : 0.55

    if showPower {
        // Hold the last live reading instead of unwrapping: FluxVM has no force unwrap.
        var watts = heldWatts
        if let liveWatts = ctx.s.vehiclePowerWatts {
            watts = liveWatts
        }
        let charging = evaChargingActive()
        var battPct = -1
        if let bp = ctx.s.vehicleBatteryPercent {
            battPct = bp
        }
        let chargingActive = charging && battPct < 100
        let kwText = fmt1(dAbs(watts) / 1000.0)
        let isRegen = watts < -40.0
        let col = chargingActive ? evaGreen() : (isRegen ? evaPurple() : mixColor(evaAmber(), evaRed(), dClamp((ctx.fx.loadOutFrac - 0.78) / 0.22, 0.0, 1.0)))
        canvas.drawText(
            text: kwText,
            x: rightX, y: topY + mHy(m, 40.0),
            size: mSp(m, 40.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(col, alpha * powerAlpha),
            align: DashTextAlign.right,
            monoDigits: true,
            glowColor: withAlpha(col, 0.26 * alpha * powerAlpha)
        )
        var unitText = chargingActive ? "kW · 充電" : (isRegen ? "kW · 回收" : "kW")
        if pm <= 0.02 && !chargingActive {
            unitText = "kW · 保持"
        }
        canvas.setFontDesign(design: DashFontDesign.standard)
        canvas.drawText(
            text: unitText,
            x: rightX, y: topY + mHy(m, 58.0),
            size: mSp(m, 11.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, alpha * powerAlpha),
            align: DashTextAlign.right
        )
        canvas.setFontDesign(design: DashFontDesign.mecha)
    }

    if pm < 0.98 && !showPower {
        let g = ctx.s.longitudinalG
        canvas.drawText(
            text: fmtSigned2(g),
            x: rightX, y: topY + mHy(m, 40.0),
            size: mSp(m, 34.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(pal.textPrimary, alpha * (1.0 - pm)),
            align: DashTextAlign.right,
            monoDigits: true
        )
        canvas.setFontDesign(design: DashFontDesign.standard)
        canvas.drawText(
            text: "G · 縱向",
            x: rightX, y: topY + mHy(m, 58.0),
            size: mSp(m, 11.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, alpha * (1.0 - pm)),
            align: DashTextAlign.right
        )
        canvas.setFontDesign(design: DashFontDesign.mecha)
    }

    let peak = ctx.s.peakPowerWatts
    if peak > 10.0 {
        canvas.setFontDesign(design: DashFontDesign.standard)
        canvas.drawText(
            text: "峰值 \(fmt1(peak / 1000.0)) kW",
            x: rightX, y: topY + mHy(m, 76.0),
            size: mSp(m, 10.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textMuted, 0.85 * alpha),
            align: DashTextAlign.right,
            monoDigits: true
        )
        canvas.setFontDesign(design: DashFontDesign.mecha)
    }
}

/// Second latch for the pilot cutout: it needs its own presence ramp, its own hysteresis around the
/// standstill threshold, and a cross-fade slot for gear swaps. Same shared-reference contract as
/// the park timeline — render calls are serialised on the render queue.
private final class EvaFigureTimeline {
    var presence: Double = 0.0
    var latched: Bool = false
    var current: String = ""
    var previous: String = ""
    var swapElapsed: Double = 9.0
}

private let evaFigureTimeline = EvaFigureTimeline()

/// Advances the pilot cutout and returns the presence, 0…1.
///
/// `showable` is the static eligibility (not a park gear, wide enough panel); the speed gate and its
/// hysteresis live in here so idle drift around the threshold can never flicker the portrait.
/// FluxVM returns one value per function, so the current / previous names and the swap progress come
/// back through the small accessors below instead of a tuple.
private func evaFigureDeploy(
    name: String,
    showable: Bool,
    speedKmh: Double,
    dt: Double,
    snap: Bool
) -> Double {
    let tl = evaFigureTimeline
    let step = dClamp(dt, 0.0, 0.12)

    // Enters below 2 km/h, leaves above 3.2: the gap is wider than the 0.5-1.5 km/h drift these
    // controllers report at a standstill, so the cutout cannot strobe when the bike creeps.
    if showable && speedKmh < 2.0 { tl.latched = true }
    if !showable || speedKmh > 3.2 { tl.latched = false }

    // Gear swaps cross-fade inside the same slot instead of popping to the next portrait. Queued
    // before the ramp so a shift landing on the same frame as the entry still fades correctly.
    if name != tl.current {
        tl.previous = tl.current
        tl.current = name
        tl.swapElapsed = 0.0
    }

    if snap {
        tl.presence = tl.latched ? 1.0 : 0.0
        tl.swapElapsed = 9.0
        return tl.presence
    }

    let target = tl.latched ? 1.0 : 0.0
    // Out slightly slower than in: retracting should read as stepping back, not as a cut.
    let tau = tl.latched ? 0.055 : 0.080
    let a = 1.0 - dExp(-step / tau)
    tl.presence += (target - tl.presence) * a
    if tl.presence > 0.999 { tl.presence = 1.0 }
    if tl.presence < 0.004 { tl.presence = 0.0 }

    tl.swapElapsed = dMin(tl.swapElapsed + step, 9.0)
    return tl.presence
}

private func evaFigureCurrent() -> String {
    return evaFigureTimeline.current
}

private func evaFigurePrevious() -> String {
    return evaFigureTimeline.previous
}

private func evaFigureSwap() -> Double {
    return dClamp(evaFigureTimeline.swapElapsed / 0.18, 0.0, 1.0)
}

private func evaFigurePresence() -> Double {
    return evaFigureTimeline.presence
}

/// Portraits ship at their own aspect ratio: forcing a wide mech into the bust shot's 2:3 slot used
/// to crop its shoulders and arms off. Height fraction lets a full-body unit read larger than a
/// seated pilot without any slot clipping.
///
/// Split into three single-value lookups because FluxVM has no tuple returns; the three tables are
/// kept adjacent so they read as one row per portrait.
private func evaFigureAspect(_ name: String) -> Double {
    if name == "evaconsole_02_berserk" { return 1.1667 }
    if name == "evaconsole_asuka_coast" { return 1.295 }
    if name == "evaconsole_asuka_white" { return 1.295 }
    if name == "evaconsole_asuka_x2" { return 0.721 }
    return 0.6667
}

private func evaFigureHeight(_ name: String) -> Double {
    // Full-body unit: fills the panel height. Entry plug cradle shot: sits high so the mid band
    // underneath stays readable.
    if name == "evaconsole_02_berserk" { return 0.708 }
    if name == "evaconsole_asuka_coast" { return 0.772 }
    if name == "evaconsole_asuka_white" { return 0.772 }
    if name == "evaconsole_asuka_x2" { return 0.760 }
    return 0.62
}

private func evaFigureCenterY(_ name: String) -> Double {
    // The cradle shot is a landscape composition (long metal seat + hex pad floor), so its vertical
    // anchor lifts to 0.34 to keep the numbers in the middle of the panel uncovered.
    if name == "evaconsole_02_berserk" { return 0.518 }
    if name == "evaconsole_asuka_coast" { return 0.581 }
    if name == "evaconsole_asuka_white" { return 0.581 }
    if name == "evaconsole_asuka_x2" { return 0.520 }
    return 0.50
}

/// One pilot / unit per gear: the plate changes identity when you shift, and the two
/// personalisation slots stay distinct from the fixed gears.
private func evaFigureName(_ gear: String) -> String {
    if gear == "A" {
        return "evaconsole_asuka_school"
    }
    if gear == "E" {
        return "evaconsole_asuka_casual"
    }
    if gear == "C" {
        return "evaconsole_asuka_coast"
    }
    if gear == "F" {
        return "evaconsole_02_berserk"
    }
    if gear == "X1" {
        return "evaconsole_asuka_white"
    }
    if gear == "X2" {
        return "evaconsole_asuka_x2"
    }
    return "evaconsole_asuka_school"
}

/// The firmware reports D / S for the C / F positions on this model, so both spellings collapse
/// onto one letter and one colour. Without this the badge showed a raw D / S and the backdrop
/// fell through to the amber fallback.
private func evaNormalizeGear(_ label: String) -> String {
    if label == "p" {
        return "P"
    }
    if label == "h" {
        return "H"
    }
    if label == "d" || label == "D" {
        return "C"
    }
    if label == "s" || label == "S" {
        return "F"
    }
    return label
}

/// Single source of truth for gear hue. Badge, backdrop and bloom all read this table.
/// A 助力 ASSIST - mint, the softest end of the ladder
/// E 经济 ECO    - the reference plate green
/// C 滑行 COAST  - cool blue, no drive torque
/// F 激烈 SPORT  - the reference plate red
/// X1 个性化 1 / X2 个性化 2 - custom slots, deliberately off the strength ladder
private func evaGearHue(_ label: String) -> DashColor {
    if label == "A" {
        return rgba(112.0, 226.0, 196.0)
    }
    if label == "E" {
        return evaGreen()
    }
    if label == "C" || label == "D" {
        return rgba(70.0, 179.0, 230.0)
    }
    if label == "F" || label == "S" {
        return rgba(226.0, 62.0, 58.0)
    }
    if label == "X1" {
        return rgba(142.0, 99.0, 200.0)
    }
    if label == "X2" {
        return rgba(224.0, 96.0, 192.0)
    }
    if label == "P" || label == "H" {
        return evaAmber()
    }
    return evaAmber()
}

private func evaGearColor(_ label: String) -> DashColor {
    return evaGearHue(label)
}

private func drawEvaGearHex(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    cx: Double,
    cy: Double,
    r: Double,
    alpha: Double
) {
    let m = ctx.metrics
    let isLockedPark = evaParkLocked(ctx)
    let rawLabel = strLen(ctx.fx.activeGearLabel) > 0 ? ctx.fx.activeGearLabel : ctx.effectiveGear.label
    // Lowercase readings are normalised, and the inferred park only fills an empty reading so a
    // reported H is never replaced by P.
    let normalized = evaNormalizeGear(rawLabel)
    let gearLabel = strLen(normalized) > 0 ? normalized : (isLockedPark ? "P" : "")
    let isParkLabel = gearLabel == "P" || gearLabel == "H"
    let mix = isParkLabel ? 1.0 : dClamp(ctx.fx.gearMix, 0.0, 1.0)
    // Park keeps the badge readable: the hero dims to 8% around it, but P / H must stay legible.
    let a = isParkLabel ? 0.88 : alpha * mix
    if a <= 0.02 || strLen(gearLabel) == 0 {
        return
    }

    let pulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)
    let col = evaGearColor(gearLabel)

    canvas.fillPath(path: evaHexPath(cx, cy, r), color: rgba(9.0, 4.0, 8.0, 0.72 * a))

    // Shift transition, three beats driving off one pulse: a shock ring expands outward, two arms
    // sweep sideways off the hex edges, and the letter pops back down from oversized to rest.
    if pulse > 0.02 {
        let ringR = r + (1.0 - pulse) * r * 1.10
        canvas.strokePath(
            path: evaHexPath(cx, cy, ringR),
            color: withAlpha(col, 0.58 * pulse * a),
            lineWidth: mLine(m, 2.2),
            cap: DashLineCap.butt,
            join: DashLineJoin.miter,
            dash: nil
        )
        canvas.strokePath(
            path: evaHexPath(cx, cy, ringR + r * 0.18),
            color: withAlpha(col, 0.26 * pulse * a),
            lineWidth: mLine(m, 1.2),
            cap: DashLineCap.butt,
            join: DashLineJoin.miter,
            dash: nil
        )
        let armX = r * (1.15 + (1.0 - pulse) * 1.5)
        let armA = 0.62 * pulse * a
        canvas.drawLine(
            x1: cx - armX, y1: cy, x2: cx - r * 0.95, y2: cy,
            color: withAlpha(col, armA), width: mLine(m, 1.6), cap: DashLineCap.round
        )
        canvas.drawLine(
            x1: cx + r * 0.95, y1: cy, x2: cx + armX, y2: cy,
            color: withAlpha(col, armA), width: mLine(m, 1.6), cap: DashLineCap.round
        )
    }

    canvas.strokePath(
        path: evaHexPath(cx, cy, r),
        color: withAlpha(col, (0.92 - 0.30 * pulse) * a),
        lineWidth: mLine(m, 1.6),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )
    canvas.strokePath(
        path: evaHexPath(cx, cy, r * 0.80),
        color: withAlpha(col, 0.30 * a),
        lineWidth: mLine(m, 1.0),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )

    let multi = strLen(gearLabel) >= 2
    let pop = 1.0 + 0.30 * pulse
    canvas.drawText(
        text: gearLabel,
        x: cx, y: cy,
        size: mSp(m, (multi ? 16.0 : 22.0) * pop),
        weight: DashFontWeight.heavy,
        color: withAlpha(col, a * (1.0 - 0.55 * pulse)),
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: withAlpha(col, 0.30 * a)
    )
}

// MARK: - mid band

private func drawEvaWave(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    alpha: Double
) {
    if alpha <= 0.02 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s

    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: "机体 G 值曲线",
        x: x, y: y + mHy(m, 6.0),
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, 0.9 * alpha),
        align: DashTextAlign.left
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)

    let top = y + mHy(m, 18.0)
    let bot = y + h
    let chartH = dMax(12.0, bot - top)

    // Zero-G centre line is the reference the trace breathes around.
    var grid = 0
    while grid <= 2 {
        let gy = top + chartH * toDouble(grid) / 2.0
        let isZero = grid == 1
        canvas.drawLine(
            x1: x, y1: gy, x2: x + w, y2: gy,
            color: withAlpha(evaAmber(), (isZero ? 0.24 : 0.08) * alpha),
            width: mLine(m, isZero ? 1.4 : 1.0),
            cap: DashLineCap.butt
        )
        grid += 1
    }

    // The trace is a first difference of speedHistory, i.e. acceleration per sample, drawn
    // symmetrically around the zero line so braking dips below and pulling away rises above.
    let hist = s.speedHistory
    let count = hist.count
    if count >= 3 {
        var peak = 1.2
        var k = 1
        while k < count {
            let d = dAbs(hist[k] - hist[k - 1])
            if d > peak {
                peak = d
            }
            k += 1
        }
        let midY = bot - chartH * 0.5
        let halfSpan = chartH * 0.42
        let denom = dMax(1.0, toDouble(count - 2))
        let trace = DashPath()
        var i = 1
        while i < count {
            let u = toDouble(i - 1) / denom
            let px = x + w * dMin(1.0, u)
            let g = dClamp((hist[i] - hist[i - 1]) / peak, -1.0, 1.0)
            let py = midY - halfSpan * g
            if i == 1 {
                trace.moveTo(px, py)
            } else {
                trace.lineTo(px, py)
            }
            i += 1
        }
        canvas.strokePath(
            path: trace,
            color: withAlpha(rgba(226.0, 236.0, 255.0), 0.92 * alpha),
            lineWidth: mLine(m, 2.0),
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )
    }
}

private func drawEvaLoad(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    alpha: Double,
    pct: Int
) {
    if alpha <= 0.02 {
        return
    }
    let m = ctx.metrics
    let outFrac = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let regenFrac = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
    let isRegen = regenFrac > 0.02 && regenFrac >= outFrac
    let frac = isRegen ? regenFrac : outFrac
    // Output reads blue above 20% battery, deep red at or below 20%; regen always green.
    let lowPct = pct <= 20
    let outCol = lowPct ? evaRed() : evaBlue()
    let hiCol = lowPct ? rgba(255.0, 120.0, 110.0) : rgba(150.0, 210.0, 245.0)
    let col = isRegen ? evaGreen() : mixColor(outCol, hiCol, dClamp((frac - 0.55) / 0.45, 0.0, 1.0))

    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: isRegen ? "回收 REGEN" : "負載 LOAD",
        x: x + w, y: y + mHy(m, 6.0),
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(isRegen ? evaGreen() : outCol, 0.92 * alpha),
        align: DashTextAlign.right
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)

    let barY = y + mHy(m, 24.0)
    let barH = mHy(m, 12.0)
    evaSegments(
        canvas: canvas, m: m,
        x: x, y: barY, w: w, h: barH,
        count: 16, frac: frac,
        onCol: col, offCol: rgba(255.0, 255.0, 255, 0.10),
        alpha: alpha
    )

    canvas.drawText(
        text: "\(roundInt(frac * 100.0))%",
        x: x + w, y: barY + barH + mHy(m, 12.0),
        size: mSp(m, 13.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(col, 0.95 * alpha),
        align: DashTextAlign.right,
        monoDigits: true
    )

    // Hazard ticks mark the redline zone of the load meter.
    canvas.fillRect(
        rect: DashRect(x: x + w - mPx(m, 3.0), y: barY, width: mPx(m, 3.0), height: barH),
        color: withAlpha(evaRed(), 0.55 * alpha)
    )
}

/// Which gears actually carry the boost. Sport and the two custom slots have it, the cruise
/// gears do not, so the gauge reads as offline there.
private func evaHasNitro(_ gear: String) -> Bool {
    return gear == "C" || gear == "F" || gear == "X1" || gear == "X2"
}

// MARK: - nitro meter

/// Nitrogen meter: sits between the speed wave and the load meter. The vehicle has no nitrogen
/// channel, so the fill follows throttle power — it climbs as you open the throttle and falls
/// back when you coast.
private func drawEvaNitro(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    gear: String,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    alpha: Double,
    syncInf: Bool
) {
    if alpha <= 0.02 || w <= 1.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let hasN2 = evaHasNitro(gear)
    let pulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)
    // The shift pulse decays 1 -> 0 and doubles as the transition progress, no stored state:
    // gears with boost charge up from empty to the live value, gears without it vent 100% -> 0.
    // v1.6.8+ puts a real Nitro tank on the snapshot: use the live level when the vehicle actually
    // reports one, otherwise keep falling back to the throttle-power estimate.
    let tankLive = ctx.s.nitro.isEnabled && (ctx.s.nitro.hasTank || ctx.s.nitro.isActive)
    let tankBurning = ctx.s.nitro.isActive && tankLive
    let target = tankLive ? dClamp(ctx.s.nitro.levelPercent / 100.0, 0.0, 1.0) : dClamp(ctx.fx.powerMix, 0.0, 1.0)
    let shown = hasN2 ? target * (1.0 - pulse) : pulse
    let dim = hasN2 ? 1.0 : (0.38 + 0.62 * pulse)
    let load = hasN2 ? (1.0 - pulse) : 0.0
    let frac = shown
    // Battery 0% / no reading: the sync rate has no upper bound, so the scale reads ∞ and the
    // limiter strip is lit solid in the watch-band yellow.
    let effFrac = syncInf ? 1.0 : frac
    let watchCol = evaHazard()
    let t = evaClockNow()
    // Two motion beats, both cheap: the gauge breathes once it nears full, and flares for a
    // moment whenever the gear changes. Everything else stays a plain read-out.
    let nearFull = dClamp((frac - 0.86) / 0.14, 0.0, 1.0)
    let breathe = 0.5 + 0.5 * dSin(t * 6.2)
    let shiftPulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)
    // A real Nitro burn overrides the ambient breathe: the gauge stays lit for as long as it lasts.
    let burnGlow = tankBurning ? (0.55 + 0.45 * breathe) : 0.0
    let flare = dClamp(
        dMax(nearFull * breathe * 0.5, burnGlow) + shiftPulse * 0.65,
        0.0,
        1.0
    )
    let hot = mixColor(
        mixColor(
            rgba(170.0, 22.0, 30.0),
            rgba(255.0, 92.0, 74.0),
            dClamp((frac - 0.72) / 0.28, 0.0, 1.0)
        ),
        rgba(255.0, 236.0, 232.0),
        flare
    )

    let overheat = dClamp((frac - 0.84) / 0.16, 0.0, 1.0)
    let alarmBlink = 0.5 + 0.5 * dSin(t * 9.0)
    let labelCol = hasN2
        ? mixColor(rgba(214.0, 48.0, 56.0), rgba(255.0, 70.0, 58.0), overheat * alarmBlink)
        : (pulse > 0.02 ? rgba(206.0, 84.0, 74.0) : rgba(128.0, 104.0, 100.0))


    canvas.drawText(
        text: syncInf
            ? "SYNC · LIMIT"
            : (hasN2
                ? (m.isCompactScreen ? "SYNC RATE" : "SYNCHRONIZATION RATE")
                : (pulse > 0.02 ? "SYNC · VENT" : "SYNC · OFFLINE")),
        x: x, y: y + mHy(m, 4.0),
        size: mSp(m, 9.6),
        weight: DashFontWeight.bold,
        color: withAlpha(syncInf ? watchCol : labelCol, 0.92 * alpha),
        align: DashTextAlign.left,
        kern: 0.4
    )

    let barY = y + mHy(m, 21.0)
    let barH = mHy(m, 12.0)
    // Wing ticks bound the scale at both ends, the way a limiter band is capped on the plate.
    let tipIn = mWx(m, 1.5)
    let tipOut = mWx(m, 5.5)
    let tipR = mHy(m, 4.0)
    let triCol = withAlpha(
        mixColor(labelCol, rgba(255.0, 240.0, 234.0), overheat * alarmBlink * 0.5),
        0.9 * alpha
    )
    let triL = DashPath()
    triL.moveTo(x - tipIn, barY + barH * 0.5)
    triL.lineTo(x - tipOut, barY + barH * 0.5 - tipR)
    triL.lineTo(x - tipOut, barY + barH * 0.5 + tipR)
    triL.close()
    canvas.fillPath(path: triL, color: triCol)
    let triR = DashPath()
    triR.moveTo(x + w + tipIn, barY + barH * 0.5)
    triR.lineTo(x + w + tipOut, barY + barH * 0.5 - tipR)
    triR.lineTo(x + w + tipOut, barY + barH * 0.5 + tipR)
    triR.close()
    canvas.fillPath(path: triR, color: triCol)
    evaSegments(
        canvas: canvas, m: m,
        x: x, y: barY, w: w, h: barH,
        count: 12, frac: effFrac,
        onCol: syncInf ? watchCol : hot,
        offCol: rgba(255.0, 255.0, 255, 0.10),
        alpha: alpha
    )

    // Limiter note under the scale; only lights up once the rate pushes into the ceiling band.
    canvas.drawText(
        text: "LIMITER",
        x: x, y: barY + barH + mHy(m, 9.0),
        size: mSp(m, 9.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, (0.42 + 0.3 * overheat) * alpha),
        align: DashTextAlign.left,
        kern: 1.5
    )
    // ∞ state hides the sync read-out: the energy-limit banner carries the warning instead.
    if !syncInf {
        canvas.drawText(
            text: (hasN2 || pulse > 0.02) ? "SYNC: \(roundInt(frac * 100.0))%" : "SYNC: --",
            x: x + w, y: barY + barH + mHy(m, 9.0),
            size: mSp(m, 9.6),
            weight: DashFontWeight.heavy,
            color: withAlpha(
                mixColor(labelCol, rgba(255.0, 238.0, 232.0), overheat * alarmBlink * 0.55),
                0.96 * alpha
            ),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    // Charging head: a bright tick rides the leading edge while the bar loads in.
    if hasN2 && load < 0.985 && frac > 0.02 {
        let headX = x + w * frac
        canvas.drawLine(
            x1: headX, y1: barY - mHy(m, 2.0), x2: headX, y2: barY + barH + mHy(m, 2.0),
            color: withAlpha(rgba(255.0, 236.0, 232.0), 0.9 * alpha),
            width: mLine(m, 2.0),
            cap: DashLineCap.round
        )
    }
}

// MARK: - entry

public func drawEvaConsoleTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "evaconsole_hot",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    evaClockTick(dt: ctx.fx.dt)
    let pal = makeEvaPalette()
    // Default face for the frame: the built-in mechanical (Chakra Petch) carries every Latin label,
    // numeral and symbol. Lines that include Chinese switch back to the standard face locally,
    // because the mechanical face ships no CJK glyphs.
    canvas.setFontDesign(design: DashFontDesign.mecha)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let m = ctx.metrics
    let sp = ctx.screen
    let hero = stage.upperHeroSlot.rect
    let navMix = dClamp(stage.navMixEase, 0.0, 1.0)
    let leftAlpha = 1.0 - navMix
    let parkMix = dClamp(1.0 - s.speedKmh / 3.0, 0.0, 1.0)
    // Standstill visuals split in two: the dim-down follows speed on its own, but the park banner
    // and its hazard wings belong to the parked state only. A bike stopped in A/E/C/F keeps its
    // READY chip instead of claiming to be parked.
    //
    // Trigger source: `evaParkLocked` (lock bit of DIS 0x01:0xB2 + speed 0). The BLE profile has no
    // kickstand field, so a deployed stand is only visible through the lock it causes.
    // Two standstill signatures share one banner: power cut with the wheel stopped (reported lock bit,
    // or a dead stop drawing nothing at all), or a steady 30-150 W trickle with the wheel stopped for
    // three seconds (the H-gear case).
    let tricklePark = evaParkTrickle(s, now: evaClockNow())
    let parkRequested = evaParkRequest(s) || tricklePark
    let parkShow = evaParkDeploy(
        locked: parkRequested,
        poweredOn: s.vehicleMainPowerOn,
        speedKmh: s.speedKmh,
        trickle: tricklePark,
        dt: ctx.fx.dt,
        snap: ctx.fx.didSnap
    )
    let parkT = evaParkElapsed()
    let parkWings = evaEaseOutCubic(evaStage(parkT, 0.0, 0.22))
    let parkGrow = evaEaseOutCubic(evaStage(parkT, 0.07, 0.26))
    var lowPct = 0
    var lowFresh = false
    if let lp = ctx.battery.percent {
        lowPct = lp
        lowFresh = true
        evaDataHold.pct = toDouble(lp)
    }
    if !lowFresh && evaDataHold.pct >= 0.0 {
        lowPct = roundInt(evaDataHold.pct)
    }
    let charging = evaChargeDetectUpdate(s, pct: lowPct, pctFresh: lowFresh)
    // Gear label still feeds the sync meter (nitro availability is per gear, not per state).
    let standGear = evaBackdropLabel(ctx)

    // 1. Full-panel honeycomb + warm core, painted before keep-out clipping (Spec v3.5 dynamic rule).
    drawEvaBackdrop(canvas: canvas, ctx: ctx)

    // 2. Parked hazard wings span the whole panel edge-to-edge; the plate covers the seam later.
    let plateW = mWx(m, 252.0)
    let plateH = mHy(m, 60.0)
    let plateX = hero.midX - plateW * 0.5
    // Anchored to the bottom of the hero slot rather than centred in it. Centred, the plate landed
    // right across the rider's face on the C-gear artwork (face spans roughly y 125-190 at 848x480,
    // the centred plate sat at 122-182). Dropping it flush to the hero floor clears every figure.
    let plateY = hero.maxY - plateH + mHy(m, 4.0)
    if parkShow > 0.004 && !charging {
        // Wings unroll outward from the plate instead of appearing whole; the chevrons keep
        // sliding right on a loop, same as the low-battery alert band.
        let wingAlpha = parkShow * (0.30 + 0.34 * parkWings)
        let leftW = plateX * parkWings
        let rightW = (sp.width - plateX - plateW) * parkWings
        let wingPitch = dMax(7.0, plateH * 0.46)
        let wingSlide = dRem(evaClockNow() * wingPitch * 0.55, wingPitch)
        if leftW > 0.5 {
            evaHazardBand(canvas: canvas, m: m, x: plateX - leftW, y: plateY, w: leftW, h: plateH, alpha: wingAlpha, slide: wingSlide, cut: mHy(m, 10.0), fillBase: false)
        }
        if rightW > 0.5 {
            evaHazardBand(canvas: canvas, m: m, x: plateX + plateW, y: plateY, w: rightW, h: plateH, alpha: wingAlpha, slide: wingSlide, cut: mHy(m, 10.0), fillBase: false)
        }
    }

    // 3. Readable HUD is clipped strictly outside the vehicle keep-outs.
    canvas.save()
    canvas.clipOutKeepouts()

    // 3a. Hero corner brackets — the plate framing from the reference.
    let arm = mWx(m, 14.0)
    let inset = mWx(m, 3.0)
    let bracketCol = withAlpha(evaAmber(), 0.30)
    let bracketW = mLine(m, 1.4)
    canvas.drawLine(x1: hero.minX + inset, y1: hero.minY + inset + arm, x2: hero.minX + inset, y2: hero.minY + inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.minX + inset, y1: hero.minY + inset, x2: hero.minX + inset + arm, y2: hero.minY + inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.maxX - inset - arm, y1: hero.minY + inset, x2: hero.maxX - inset, y2: hero.minY + inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.maxX - inset, y1: hero.minY + inset, x2: hero.maxX - inset, y2: hero.minY + inset + arm, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.minX + inset, y1: hero.maxY - inset - arm, x2: hero.minX + inset, y2: hero.maxY - inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.minX + inset, y1: hero.maxY - inset, x2: hero.minX + inset + arm, y2: hero.maxY - inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.maxX - inset - arm, y1: hero.maxY - inset, x2: hero.maxX - inset, y2: hero.maxY - inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)
    canvas.drawLine(x1: hero.maxX - inset, y1: hero.maxY - inset - arm, x2: hero.maxX - inset, y2: hero.maxY - inset, color: bracketCol, width: bracketW, cap: DashLineCap.butt)

    // 3b. Battery zone (collapses first when the map docks).
    let heroPadX = mWx(m, 8.0)
    let batteryW = mWx(m, 118.0)

    // 3b0. Unit / pilot plate: point-matrix capitals held inside a thin sighting reticle. It rides
    // the hairline gap above the battery block, so it never competes with the charge read-out.
    if leftAlpha > 0.05 {
        let unitX = hero.minX + mWx(m, 2.0)
        let unitY = hero.minY + mHy(m, 2.0)
        let unitW = batteryW + mWx(m, 16.0)
        let unitH = mHy(m, 30.0)
        let unitCol = withAlpha(evaAmber(), 0.52 * leftAlpha)
        let unitArmX = mWx(m, 6.0)
        let unitArmY = mHy(m, 4.0)
        let unitLw = mLine(m, 1.0)
        canvas.drawLine(x1: unitX, y1: unitY + unitArmY, x2: unitX, y2: unitY, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX, y1: unitY, x2: unitX + unitArmX, y2: unitY, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX + unitW - unitArmX, y1: unitY, x2: unitX + unitW, y2: unitY, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX + unitW, y1: unitY, x2: unitX + unitW, y2: unitY + unitArmY, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX, y1: unitY + unitH - unitArmY, x2: unitX, y2: unitY + unitH, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX, y1: unitY + unitH, x2: unitX + unitArmX, y2: unitY + unitH, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX + unitW - unitArmX, y1: unitY + unitH, x2: unitX + unitW, y2: unitY + unitH, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawLine(x1: unitX + unitW, y1: unitY + unitH - unitArmY, x2: unitX + unitW, y2: unitY + unitH, color: unitCol, width: unitLw, cap: DashLineCap.butt)
        canvas.drawText(
            text: "UNIT-02",
            x: unitX + mWx(m, 6.0), y: unitY + mHy(m, 2.0),
            size: mSp(m, 9.2),
            weight: DashFontWeight.bold,
            color: withAlpha(evaAmber(), 0.88 * leftAlpha),
            align: DashTextAlign.left,
            kern: 2.0,
            monoDigits: true
        )
        canvas.drawText(
            text: "PILOT：ASUKA",
            x: unitX + mWx(m, 6.0), y: unitY + mHy(m, 16.0),
            size: mSp(m, 9.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textMuted, 0.82 * leftAlpha),
            align: DashTextAlign.right,
            kern: 1.3,
            monoDigits: true
        )
    }

    drawEvaBattery(
        canvas: canvas, ctx: ctx, pal: pal,
        x: hero.minX + heroPadX,
        y: hero.minY + mHy(m, 32.0),
        w: batteryW,
        alpha: leftAlpha * (1.0 - 0.92 * parkMix)
    )

    // 3b1. Low-battery latch — lowPct/lowFresh were read above for the charger detector. The warning
    // fires only once a real or latched reading exists, and never on a stale unknown.
    let lowAlert = (lowFresh || evaDataHold.pct >= 0.0) && lowPct <= 20
    // Battery at 0%, or a complete absence of readings (no live percent and no latch), pushes the
    // sync rate to ∞ and draws the limiter watch-band. A missing reading is never treated as 0%.
    let batteryUnknown = !lowFresh && evaDataHold.pct < 0.0
    let batteryEmpty = (lowFresh || evaDataHold.pct >= 0.0) && lowPct == 0
    let syncInf = batteryUnknown || batteryEmpty

    // 3c. Speed: zone width shrinks with the battery zone so digits never crowd the map.
    let outW = mWx(m, 132.0)
    let zoneL = hero.minX + heroPadX + batteryW * leftAlpha + mWx(m, 6.0)
    let zoneR = hero.maxX - heroPadX - outW
    let speedCx = (zoneL + zoneR) * 0.5
    let speedText = "\(iMax(0, roundInt(s.speedKmh)))"
    let fitPt = (zoneR - zoneL) / (toDouble(iMax(2, strLen(speedText))) * 0.68)
    let heightPt = dClamp(hero.height * 0.56, 92.0, 190.0) * (strLen(speedText) >= 3 ? 1.0 : 1.10)
    let speedSz = dMin(dMin(mSp(m, heightPt), fitPt), hero.height * 0.58)
    let speedCy = hero.midY + mHy(m, 6.0)
    // Fire the AT-field sweep off the portrait's own cross-fade clock so a gear shift animates the
    // pilot and the digits as one gesture.
    evaSpeedSweepTick(dt: ctx.fx.dt, swapProgress: evaFigureSwap(), presence: evaFigurePresence())
    drawEvaSpeed(
        canvas: canvas, ctx: ctx, pal: pal,
        cx: speedCx, cy: speedCy, size: speedSz,
        ghost: !m.isCompactScreen,
        alpha: 1.0 - parkMix,
        sweep: evaSpeedSweep.phase
    )

    // 3d. Status tag above the digits. One plate, three states: READY while riding, PARK at a
    // standstill, CAUTION the moment speed or load saturates. CAUTION blinks so a red chip never
    // reads as a stale frame.
    var badgeText = "READY"
    var tagCol = rgba(96.0, 224.0, 150.0)
    var badgeBlink = 1.0
    if parkShow > 0.5 {
        badgeText = "PARK"
        tagCol = evaAmber()
    } else if s.speedKmh > 55.0 || ctx.fx.powerMix > 0.94 {
        badgeText = "CAUTION"
        tagCol = rgba(228.0, 52.0, 48.0)
        badgeBlink = 0.52 + 0.48 * dSin(evaClockNow() * 7.4)
    }
    let tagW = mWx(m, 24.0) + toDouble(strLen(badgeText)) * mSp(m, 7.4)
    let tagH = mHy(m, 21.0)
    let tagY = hero.minY + mHy(m, 12.0)
    canvas.fillPath(
        path: evaPlatePath(speedCx - tagW * 0.5, tagY, tagW, tagH, mHy(m, 7.0)),
        color: withAlpha(tagCol, 0.16 * badgeBlink)
    )
    canvas.strokePath(
        path: evaPlatePath(speedCx - tagW * 0.5, tagY, tagW, tagH, mHy(m, 7.0)),
        color: withAlpha(tagCol, 0.85 * badgeBlink),
        lineWidth: mLine(m, 1.2),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )
    canvas.drawText(
        text: badgeText,
        x: speedCx, y: tagY + tagH * 0.5,
        size: mSp(m, 10.5),
        weight: DashFontWeight.heavy,
        color: withAlpha(tagCol, 0.95 * badgeBlink),
        align: DashTextAlign.center,
        kern: 2.0
    )

    // 3e. Gear hex emblem + output zone on the right.
    let outRight = hero.maxX - heroPadX
    drawEvaGearHex(
        canvas: canvas, ctx: ctx,
        cx: outRight - mWx(m, 22.0),
        cy: hero.minY + mHy(m, 34.0),
        r: mWx(m, 21.0),
        // The badge never dims with the hero: at a standstill the gear is the one thing
        // worth reading, so P / H hold 0.88 and every riding gear stays fully lit.
        alpha: 1.0
    )
    drawEvaOutput(
        canvas: canvas, ctx: ctx, pal: pal,
        rightX: outRight,
        topY: hero.minY + mHy(m, 64.0),
        alpha: 1.0 - 0.92 * parkMix
    )

    // 3e2. GPS fix chip pinned above the gear emblem; the coordinate gutter stays reserved because
    // the phone only ever hands the app a formatted address, never raw lat/long.
    let gpsLock = navMix > 0.5
    let gpsCol = gpsLock ? evaGreen() : rgba(232.0, 190.0, 60.0)
    canvas.drawText(
        text: gpsLock ? "GPS FIX" : "GPS LOST",
        x: outRight, y: hero.minY + mHy(m, 2.0),
        size: mSp(m, 9.0),
        weight: DashFontWeight.bold,
        color: withAlpha(gpsCol, 0.82),
        align: DashTextAlign.right,
        kern: 1.2
    )
    canvas.fillCircle(
        cx: outRight - mWx(m, 38.0), cy: hero.minY + mHy(m, 7.6),
        radius: mPx(m, 2.0),
        color: withAlpha(gpsCol, 0.9)
    )
    if sp.width >= 900.0 {
        canvas.drawText(
            text: "COORD --",
            x: outRight - mWx(m, 72.0), y: hero.minY + mHy(m, 2.0),
            size: mSp(m, 8.6),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textMuted, 0.42),
            align: DashTextAlign.right,
            kern: 0.6,
            monoDigits: true
        )
    }

    // 3f. Telemetry source chip, kept in the hero's lower-left gutter.
    let src = sourceIndicator(s: s, darkStyle: true)
    let srcX = hero.minX + heroPadX
    let srcY = hero.maxY - mHy(m, 12.0)
    canvas.fillCircle(cx: srcX + mPx(m, 3.0), cy: srcY, radius: mPx(m, 3.0), color: withAlpha(src.color, 0.86))
    canvas.drawText(
        text: src.label,
        x: srcX + mPx(m, 11.0), y: srcY,
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, 0.88),
        align: DashTextAlign.left,
        monoDigits: true
    )

    // 3g. Map viewport (docks left, mirrors right on top-left keepout vehicles).
    drawNavViewportWidget(
        canvas: canvas,
        slot: stage.navSlot,
        slideOffsetX: stage.navSlideOffsetX,
        ctx: ctx,
        pal: pal,
        frameStyle: NavFrameStyle.seamlessVignette
    )

    // 3h. Parked plate: grows out of a hairline, then the glyphs drop in one by one.
    if parkShow > 0.004 && !charging {
        let plateHNow = dMax(mHy(m, 2.0), plateH * parkGrow)
        let plateYNow = plateY + (plateH - plateHNow) * 0.5
        let cutNow = dMin(mHy(m, 12.0), plateHNow * 0.42)
        let plateA = parkShow * evaStage(parkT, 0.0, 0.09)
        let platePath = evaPlatePath(plateX, plateYNow, plateW, plateHNow, cutNow)

        canvas.fillPath(path: platePath, color: rgba(10.0, 4.0, 9.0, 0.94 * plateA))
        canvas.strokePath(
            path: platePath,
            color: withAlpha(evaHazard(), 0.92 * plateA),
            lineWidth: mLine(m, 1.8),
            cap: DashLineCap.butt,
            join: DashLineJoin.miter,
            dash: nil
        )

        // Latched outline: a thin amber frame that keeps breathing while the bike stays parked.
        if parkT > 0.42 {
            let breathe = 0.5 + 0.5 * dSin((parkT - 0.42) * 2.3)
            let pad = mLine(m, 3.0)
            canvas.strokePath(
                path: evaPlatePath(
                    plateX - pad, plateYNow - pad,
                    plateW + pad * 2.0, plateHNow + pad * 2.0,
                    cutNow + pad * 0.7
                ),
                color: withAlpha(evaHazard(), 0.30 * parkShow * breathe),
                lineWidth: mLine(m, 1.0),
                cap: DashLineCap.butt,
                join: DashLineJoin.miter,
                dash: nil
            )
        }

        // 駐車中 drops in character by character, 45 ms apart.
        let headSize = mSp(m, 24.0)
        let headA = parkShow * evaStage(parkT, 0.24, 0.10)
        if headA > 0.01 && plateHNow > mHy(m, 30.0) {
            canvas.setFontDesign(design: DashFontDesign.standard)
            let glyphs: [String] = ["駐", "車", "中"]
            let slot = headSize * 1.16
            for idx in 0..<3 {
                let start = 0.24 + toDouble(idx) * 0.045
                let glyphA = headA * evaStage(parkT, start, 0.11)
                if glyphA <= 0.01 { continue }
                let drop = (1.0 - evaEaseOutCubic(evaStage(parkT, start, 0.16))) * mHy(m, 10.0)
                canvas.drawText(
                    text: glyphs[idx],
                    x: hero.midX + (toDouble(idx) - 1.0) * slot,
                    y: plateY + plateH * 0.40 + drop,
                    size: headSize,
                    weight: DashFontWeight.heavy,
                    color: withAlpha(rgba(244.0, 237.0, 228.0), glyphA),
                    align: DashTextAlign.center,
                    kern: 0.0
                )
            }
            canvas.setFontDesign(design: DashFontDesign.mecha)
        }

        let subA = parkShow * evaStage(parkT, 0.34, 0.13)
        if subA > 0.01 && plateHNow > mHy(m, 46.0) {
            canvas.setFontDesign(design: DashFontDesign.standard)
            canvas.drawText(
                text: "PARKED · 動力停止",
                x: hero.midX, y: plateY + plateH * 0.74,
                size: mSp(m, 9.5),
                weight: DashFontWeight.bold,
                color: withAlpha(evaHazard(), 0.85 * subA),
                align: DashTextAlign.center,
                kern: 1.4
            )
            canvas.setFontDesign(design: DashFontDesign.mecha)
        }

        // Single scan pass on deploy; never repeats while the plate just sits there.
        if parkT < 0.62 {
            let scanP = evaEaseOutCubic(evaStage(parkT, 0.04, 0.44))
            let scanY = plateY + plateH * scanP
            let scanA = parkShow * 0.55 * evaStage(parkT, 0.04, 0.06) * (1.0 - evaStage(parkT, 0.40, 0.18))
            if scanA > 0.01 {
                canvas.fillRect(
                    rect: DashRect(
                        x: plateX + mWx(m, 3.0),
                        y: scanY - mHy(m, 1.1),
                        width: plateW - mWx(m, 6.0),
                        height: mHy(m, 2.2)
                    ),
                    color: withAlpha(evaHazard(), scanA)
                )
            }
        }
    }

    // 3h2. Pilot tracking overlay: scanlines, reticle, AT field, sync wave, MAG read-out, noise.
    var hudName = evaFigureCurrent()
    if strLen(hudName) == 0 {
        hudName = evaFigureName(evaNormalizeGear(ctx.effectiveGear.label))
    }
    var hudFigH = sp.height * 0.66
    var hudFigW = hudFigH * 0.90
    var hudFigCy = sp.height * 0.52
    if strLen(hudName) > 0 {
        hudFigH = sp.height * evaFigureHeight(hudName)
        hudFigW = hudFigH * evaFigureAspect(hudName)
        hudFigCy = sp.height * evaFigureCenterY(hudName)
    }
    drawEvaTacticalHud(
        canvas: canvas, ctx: ctx, pal: pal, hero: hero,
        spW: sp.width, spH: sp.height,
        figW: hudFigW, figH: hudFigH, figCy: hudFigCy,
        gearCol: evaGearColor(ctx.effectiveGear.label),
        parkMix: parkMix,
        alpha: 1.0
    )

    // 3h3. Banner stack, highest priority first: energy-limit (0% / no reading), then the external
    // charging banner, then the low-power warning. Only one banner rides the hero at a time.
    if syncInf {
        drawEvaEnergyLimitBanner(
            canvas: canvas, ctx: ctx, pal: pal, hero: hero,
            parkShow: parkShow, alpha: 1.0
        )
    } else if charging {
        drawEvaChargingBanner(
            canvas: canvas, ctx: ctx, pal: pal, hero: hero,
            pct: lowPct, parkShow: parkShow, alpha: 1.0
        )
    } else if lowAlert {
        drawEvaLowBatteryAlert(
            canvas: canvas, ctx: ctx, pal: pal, hero: hero,
            pct: lowPct, parkShow: parkShow, alpha: 1.0
        )
    }

    // 3i. Mid band: hazard divider, speed sync wave, discrete load meter.
    let mid = stage.midLoadSlot.rect
    evaHazardBand(canvas: canvas, m: m, x: 0.0, y: mid.minY, w: sp.width, h: mHy(m, 7.0), alpha: 1.0)

    let midTop = mid.minY + mHy(m, 15.0)
    let midH = dMax(30.0, mid.maxY - midTop - mHy(m, 2.0))
    // Three columns: half-width speed wave, nitrogen meter, load meter.
    let gap = mWx(m, 22.0)
    let waveW = (mid.width - mWx(m, 18.0)) * 0.29
    let loadWTarget = mid.width - (mid.width - mWx(m, 18.0)) * 0.58 - gap
    let n2W = mid.width - waveW - loadWTarget - gap * 2.0
    let drawN2 = sp.width >= 700.0 && (n2W > mWx(m, 74.0) || syncInf)

    drawEvaWave(
        canvas: canvas, ctx: ctx, pal: pal,
        x: mid.minX, y: midTop, w: waveW, h: midH,
        alpha: 1.0
    )

    var loadX = mid.minX + waveW + gap
    if drawN2 {
        drawEvaNitro(
            canvas: canvas, ctx: ctx, pal: pal, gear: standGear,
            x: mid.minX + waveW + gap, y: midTop, w: n2W, h: midH,
            alpha: 1.0, syncInf: syncInf
        )
        loadX = mid.minX + waveW + n2W + gap * 2.0
    }

    drawEvaLoad(
        canvas: canvas, ctx: ctx, pal: pal,
        x: loadX,
        y: midTop,
        w: mid.maxX - loadX,
        h: midH,
        alpha: 1.0,
        pct: lowPct
    )

    // 3j. Lower deck: optional TPMS row, hairline, then four bordered cells.
    let lowX0 = stage.lowerLeftSlot.rect.minX
    let lowX1 = stage.lowerRightSlot.rect.maxX
    let span = dMax(140.0, lowX1 - lowX0)
    var rowTop = stage.lowerLeftSlot.rect.minY + mHy(m, 1.0)

    if hasPriorityTirePressure(ctx) {
        let tpW = dMin(span, mWx(m, 300.0))
        drawTirePressureWidget(
            canvas: canvas,
            rect: DashRect(x: lowX0 + (span - tpW) * 0.5, y: rowTop, width: tpW, height: mHy(m, 20.0)),
            ctx: ctx, pal: pal, showFrame: false
        )
        rowTop = rowTop + mHy(m, 22.0)
    }

    canvas.drawLine(
        x1: lowX0, y1: rowTop, x2: lowX1, y2: rowTop,
        color: withAlpha(evaAmber(), 0.42),
        width: mLine(m, 1.2),
        cap: DashLineCap.butt
    )

    let cellN = 4
    let cellW = span / toDouble(cellN)
    let cellTop = rowTop + mHy(m, 8.0)

    var seps = 1
    while seps < cellN {
        let sx = lowX0 + cellW * toDouble(seps)
        canvas.drawLine(
            x1: sx, y1: rowTop + mHy(m, 4.0), x2: sx, y2: stage.lowerRightSlot.rect.maxY,
            color: withAlpha(evaAmber(), 0.18),
            width: mLine(m, 1.0),
            cap: DashLineCap.butt
        )
        seps += 1
    }

    let trip = formatSingleMetric(kind: MetricKind.tripDistance, ctx: ctx, pal: pal)
    var rangeM = formatSingleMetric(kind: MetricKind.avgSpeed, ctx: ctx, pal: pal)
    if s.vehicleRangeKm != nil {
        rangeM = formatSingleMetric(kind: MetricKind.vehicleRange, ctx: ctx, pal: pal)
    }
    var fourth = formatSingleMetric(kind: MetricKind.maxSpeed, ctx: ctx, pal: pal)
    if navMix > 0.5 && ctx.battery.percent != nil {
        fourth = formatSingleMetric(kind: MetricKind.vehicleBattery, ctx: ctx, pal: pal)
    }
    let clock = formatSingleMetric(kind: MetricKind.clock, ctx: ctx, pal: pal)

    drawEvaCell(canvas: canvas, m: m, pal: pal, cx: lowX0 + cellW * 0.5, topY: cellTop, label: "RANGE", value: trip.value, unit: trip.unit, color: trip.color)
    drawEvaCell(canvas: canvas, m: m, pal: pal, cx: lowX0 + cellW * 1.5, topY: cellTop, label: "VELOCITY", value: rangeM.value, unit: rangeM.unit, color: rangeM.color)
    drawEvaCell(canvas: canvas, m: m, pal: pal, cx: lowX0 + cellW * 2.5, topY: cellTop, label: "MAX SPEED", value: fourth.value, unit: fourth.unit, color: fourth.color)
    drawEvaCell(canvas: canvas, m: m, pal: pal, cx: lowX0 + cellW * 3.5, topY: cellTop, label: "MISSION TIME", value: clock.value, unit: clock.unit, color: clock.color)

    canvas.restore()

    // 4. Bottom hazard hairline rides the panel edge, outside the keep-out clip for a full-bleed look.
    canvas.fillRect(
        rect: DashRect(x: 0.0, y: sp.height - mHy(m, 3.0), width: sp.width, height: mHy(m, 3.0)),
        color: withAlpha(evaAmber(), 0.30)
    )
}

// MARK: - tactical HUD

/// Pilot tracking overlay. Scanlines over the hero band, a red sighting reticle clamped to the
/// portrait box, the AT field ringing her head, a sync waveform on her left, a MAG read-out on her
/// right, a NERV watermark in the corner and a fault-noise hairline along the bottom edge.
/// Every anchor is derived from the portrait box, so nothing here lands on the digits or the deck.
private func drawEvaTacticalHud(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    hero: DashRect,
    spW: Double,
    spH: Double,
    figW: Double,
    figH: Double,
    figCy: Double,
    gearCol: DashColor,
    parkMix: Double,
    alpha: Double
) {
    if alpha <= 0.03 || figW < 12.0 || figH < 12.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let t = evaClockNow()
    let cx = spW * 0.5
    let spd = dClamp(s.speedKmh / 65.0, 0.0, 1.0)
    let breath = 0.5 + 0.5 * dSin(t * 1.5)
    let hudLive = 1.0 - 0.72 * parkMix

    // a. Scanlines: three faint bands drifting down the hero, faster with speed.
    var k = 0
    while k < 3 {
        let band = hero.height
        let yy = hero.minY + dRem(t * (12.0 + 22.0 * spd) + toDouble(k) * band / 3.0, band)
        canvas.drawLine(
            x1: hero.minX + mWx(m, 3.0), y1: yy,
            x2: hero.maxX - mWx(m, 3.0), y2: yy,
            color: rgba(255.0, 255.0, 255.0, 0.07 * alpha),
            width: mLine(m, 1.2),
            cap: DashLineCap.butt
        )
        canvas.drawLine(
            x1: hero.minX + mWx(m, 3.0), y1: yy + mHy(m, 1.9),
            x2: hero.maxX - mWx(m, 3.0), y2: yy + mHy(m, 1.7),
            color: rgba(255.0, 255.0, 255.0, 0.035 * alpha),
            width: mLine(m, 1.0),
            cap: DashLineCap.butt
        )
        k += 1
    }

    // b. Sighting reticle: four L arms that breathe with the link, red like a tracker lock.
    let lockEase = 0.7 + 0.3 * dSin(t * 2.3)
    let frameCol = withAlpha(rgba(232.0, 66.0, 58.0), (0.34 + 0.28 * lockEase) * (0.30 + 0.70 * parkMix))
    let fX0 = dMax(cx - figW * 0.5 - mWx(m, 3.0), hero.minX + mWx(m, 2.0))
    let fX1 = dMin(cx + figW * 0.5 + mWx(m, 3.0), hero.maxX - mWx(m, 2.0))
    let fY0 = dMax(hero.minY + mHy(m, 4.0), figCy - figH * 0.5 + mHy(m, 2.0))
    let fY1 = dMin(hero.maxY - mHy(m, 2.0), figCy + figH * 0.40)
    let aX = mWx(m, 12.0)
    let aY = mHy(m, 12.0)
    let fLw = mLine(m, 1.4)
    canvas.drawLine(x1: fX0, y1: fY0 + aY, x2: fX0, y2: fY0, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX0, y1: fY0, x2: fX0 + aX, y2: fY0, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX1 - aX, y1: fY0, x2: fX1, y2: fY0, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX1, y1: fY0, x2: fX1, y2: fY0 + aY, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX0, y1: fY1 - aY, x2: fX0, y2: fY1, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX0, y1: fY1, x2: fX0 + aX, y2: fY1, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX1 - aX, y1: fY1, x2: fX1, y2: fY1, color: frameCol, width: fLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: fX1, y1: fY1 - aY, x2: fX1, y2: fY1, color: frameCol, width: fLw, cap: DashLineCap.butt)

    // c. AT field: two hex rings breathing around her head, tinted by the gear hue.
    let headCy = figCy - figH * 0.30
    let fieldBase = figW * 0.085 + mWx(m, 2.5)
    let fieldPulse = 0.86 + 0.14 * dSin(t * (1.1 + 2.4 * spd))
    let fieldCol = withAlpha(
        mixColor(rgba(118.0, 188.0, 255.0), gearCol, 0.30),
        (0.17 + 0.10 * breath + 0.13 * spd) * (0.35 + 0.65 * parkMix) * alpha
    )
    var ring = 0
    while ring < 2 {
        let rr = fieldBase * fieldPulse * (1.0 + 0.36 * toDouble(ring))
        canvas.strokePath(
            path: evaHexPath(cx, headCy, rr),
            color: fieldCol,
            lineWidth: mLine(m, 1.4),
            cap: DashLineCap.butt,
            join: DashLineJoin.miter,
            dash: nil
        )
        ring += 1
    }

    // d. Sync waveform on her left, flat at a standstill and rough under load.
    let waveX0 = hero.minX + mWx(m, 10.0)
    let waveX1 = dMin(cx - figW * 0.245, waveX0 + mWx(m, 148.0))
    let waveW = waveX1 - waveX0
    if waveW > mWx(m, 42.0) {
        let waveH = mHy(m, 24.0)
        // Drops clear of the battery block on 848-class screens, where the left gutter is fully
        // taken by the cell read-out.
        let waveTop = dMax(headCy - mHy(m, 12.0), hero.minY + mHy(m, 172.0))
        let gcol = evaGreen()
        canvas.drawText(
            text: "SYNC WAVE",
            x: waveX0, y: waveTop - mHy(m, 13.0),
            size: mSp(m, 7.4),
            weight: DashFontWeight.bold,
            color: withAlpha(gcol, (0.52 + 0.22 * spd) * hudLive),
            align: DashTextAlign.left,
            kern: 1.6
        )
        canvas.drawLine(
            x1: waveX0, y1: waveTop + waveH,
            x2: waveX1, y2: waveTop + waveH,
            color: withAlpha(gcol, 0.15 * hudLive),
            width: mLine(m, 0.9),
            cap: DashLineCap.butt
        )
        let trace = DashPath()
        let steps = 20
        var i = 0
        while i < steps {
            let uu = toDouble(i) / toDouble(steps - 1)
            let px = waveX0 + waveW * uu
            let ph = t * (1.6 + 8.0 * spd) + uu * 9.4
            let v = dSin(ph) * 0.56 + dSin(ph * 2.4 + 1.2) * 0.27 + dSin(ph * 4.9 + 0.3) * 0.17
            let amp = waveH * (0.34 + 0.64 * spd)
            let py = waveTop + waveH - amp * (0.5 + 0.5 * v)
            if i == 0 {
                trace.moveTo(px, py)
            } else {
                trace.lineTo(px, py)
            }
            i += 1
        }
        canvas.strokePath(
            path: trace,
            color: withAlpha(gcol, (0.46 + 0.38 * spd) * hudLive),
            lineWidth: mLine(m, 1.4),
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )
    }

    // e. MAG read-out on her right. The protocol has no target vector, so the range field is the
    // one distance the vehicle actually reports and the rest stays a labelled placeholder.
    let readX1 = dMin(spW * 0.70, hero.maxX - mWx(m, 56.0))
    let readX0 = readX1 - mWx(m, 104.0)
    if readX0 > cx + mWx(m, 4.0) && parkMix < 0.5 {
        let y0 = hero.minY + mHy(m, 22.0)
        canvas.drawText(
            text: "TARGET",
            x: readX0, y: y0,
            size: mSp(m, 7.2),
            weight: DashFontWeight.bold,
            color: withAlpha(rgba(150.0, 208.0, 255.0), 0.70 * hudLive),
            align: DashTextAlign.left,
            kern: 1.3
        )
        canvas.drawText(
            text: "LOCK",
            x: readX1, y: y0,
            size: mSp(m, 7.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(rgba(226.0, 62.0, 58.0), (0.42 + 0.40 * lockEase) * hudLive),
            align: DashTextAlign.right,
            kern: 1.4
        )
        var magTxt = "MAG --"
        if let rr = s.vehicleRangeKm {
            magTxt = "MAG \(fmt1(rr)) km"
        }
        canvas.drawText(
            text: magTxt,
            x: readX0, y: y0 + mHy(m, 12.0),
            size: mSp(m, 10.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(pal.textSecondary, 0.88 * hudLive),
            align: DashTextAlign.left,
            kern: 0.7,
            monoDigits: true
        )
    }

    // f. NERV watermark, sitting just under the hero's lower edge so the portrait stays clean.
    canvas.drawText(
        text: "NERV",
        x: hero.maxX - mWx(m, 8.0), y: hero.maxY - mHy(m, 22.0),
        size: mSp(m, 15.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(evaAmber(), 0.035 * alpha),
        align: DashTextAlign.right,
        kern: 3.0
    )

    // g. Fault-noise hairline along the deck edge, flickering like a worn CRT.
    let noiseY = spH - mHy(m, 5.0)
    canvas.drawLine(
        x1: 0.0, y1: noiseY, x2: spW, y2: noiseY,
        color: withAlpha(evaAmber(), 0.10 * alpha),
        width: mLine(m, 0.8),
        cap: DashLineCap.butt
    )
    var seg = 0
    while seg < 16 {
        let u2 = (toDouble(seg) + 0.5) / 16.0
        let sx = spW * u2
        let flick = dAbs(dSin(t * (9.0 + toDouble(seg) * 1.7) + toDouble(seg) * 2.13))
        let flick2 = flick * flick
        if flick2 > 0.22 {
            canvas.drawLine(
                x1: sx, y1: noiseY,
                x2: sx + mWx(m, 4.0) + mWx(m, 18.0) * flick2, y2: noiseY,
                color: rgba(255.0, 250.0, 245.0, 0.22 * flick2 * alpha),
                width: mLine(m, 1.0),
                cap: DashLineCap.butt
            )
        }
        seg += 1
    }
}

// MARK: - low battery alert

/// Low-battery takeover: an edge-to-edge hazard wing the same height as the parked plate, chevrons
/// sliding right on a loop, with a 252x60 cut plate floating on it carrying the 「电量告急」 title.
/// Fires at ≤20% on a real or latched reading; yields to the parked banner at a standstill, and
/// gives way to the ∞ limiter watch at 0% / no reading.
private func drawEvaLowBatteryAlert(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    hero: DashRect,
    pct: Int,
    parkShow: Double,
    alpha: Double
) {
    if alpha <= 0.03 {
        return
    }
    let m = ctx.metrics
    let t = evaClockNow()

    // The parked banner owns the same strip at a standstill; yield to it.
    if parkShow > 0.5 {
        return
    }

    // Same geometry as the parked plate: 252x60, flush to the hero floor, centred.
    let plateW = mWx(m, 252.0)
    let plateH = mHy(m, 60.0)
    let plateX = hero.midX - plateW * 0.5
    let plateY = hero.maxY - plateH + mHy(m, 4.0)

    // Edge-to-edge hazard wings, chevrons sliding right on a loop (identical to the parked banner).
    let wingPitch = dMax(7.0, plateH * 0.46)
    let wingSlide = dRem(t * wingPitch * 0.55, wingPitch)
    evaHazardBand(
        canvas: canvas, m: m,
        x: hero.minX, y: plateY, w: hero.width, h: plateH,
        alpha: 0.92 * alpha, slide: wingSlide, cut: mHy(m, 10.0), fillBase: false
    )

    // Central cut plate floating on the band.
    let pulse = 0.66 + 0.34 * dSin(t * 5.4)
    let cut = mHy(m, 12.0)
    let platePath = evaPlatePath(plateX, plateY, plateW, plateH, cut)
    canvas.fillPath(path: platePath, color: rgba(10.0, 4.0, 9.0, 0.94 * alpha))
    canvas.strokePath(
        path: platePath,
        color: withAlpha(evaHazard(), 0.92 * alpha),
        lineWidth: mLine(m, 1.8),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )
    // Latched outline breathing around the plate.
    let pad = mLine(m, 3.0)
    canvas.strokePath(
        path: evaPlatePath(plateX - pad, plateY - pad, plateW + pad * 2.0, plateH + pad * 2.0, cut + pad * 0.7),
        color: withAlpha(evaHazard(), 0.30 * pulse * alpha),
        lineWidth: mLine(m, 1.0),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )

    // Chinese title keeps the system face; the latin subtitle rides the mecha face.
    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: "电量告急",
        x: hero.midX, y: plateY + plateH * 0.40,
        size: mSp(m, 24.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(rgba(244.0, 237.0, 228.0), alpha),
        align: DashTextAlign.center,
        kern: 0.0
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)
    canvas.drawText(
        text: "LOW POWER · INTERNAL",
        x: hero.midX, y: plateY + plateH * 0.74,
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(evaHazard(), 0.85 * alpha),
        align: DashTextAlign.center,
        kern: 1.4
    )
}

/// 0% / no-reading takeover: the same winged hazard band and chamfered plate as the low-power
/// banner, but red-lit for the more severe state. The caption rotates between two EVA alarm lines
/// so the message does not sit static. Yields to the parked banner at a standstill.
private func drawEvaEnergyLimitBanner(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    hero: DashRect,
    parkShow: Double,
    alpha: Double
) {
    if alpha <= 0.03 {
        return
    }
    let m = ctx.metrics
    let t = evaClockNow()
    if parkShow > 0.5 {
        return
    }

    let plateW = mWx(m, 252.0)
    let plateH = mHy(m, 60.0)
    let plateX = hero.midX - plateW * 0.5
    let plateY = hero.maxY - plateH + mHy(m, 4.0)

    let wingPitch = dMax(7.0, plateH * 0.46)
    let wingSlide = dRem(t * wingPitch * 0.55, wingPitch)
    evaHazardBand(
        canvas: canvas, m: m,
        x: hero.minX, y: plateY, w: hero.width, h: plateH,
        alpha: 0.92 * alpha, slide: wingSlide, cut: mHy(m, 10.0), fillBase: false
    )

    let pulse = 0.66 + 0.34 * dSin(t * 5.4)
    let cut = mHy(m, 12.0)
    let platePath = evaPlatePath(plateX, plateY, plateW, plateH, cut)
    canvas.fillPath(path: platePath, color: rgba(10.0, 4.0, 9.0, 0.94 * alpha))
    canvas.strokePath(
        path: platePath,
        color: withAlpha(evaRed(), 0.92 * alpha),
        lineWidth: mLine(m, 1.8),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )
    let pad = mLine(m, 3.0)
    canvas.strokePath(
        path: evaPlatePath(plateX - pad, plateY - pad, plateW + pad * 2.0, plateH + pad * 2.0, cut + pad * 0.7),
        color: withAlpha(evaRed(), 0.30 * pulse * alpha),
        lineWidth: mLine(m, 1.0),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )

    // Rotating warning caption: energy depleted / active time limit reached.
    let slot = toInt(dRem(t * 0.5, 2.0))
    let title = slot == 0 ? "能源耗尽" : "已达活动时限"
    let sub = slot == 0 ? "ENERGY DEPLETED" : "ACTIVE LIMIT"

    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: title,
        x: hero.midX, y: plateY + plateH * 0.40,
        size: mSp(m, 24.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(rgba(244.0, 237.0, 228.0), alpha),
        align: DashTextAlign.center,
        kern: 0.0
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)
    canvas.drawText(
        text: sub,
        x: hero.midX, y: plateY + plateH * 0.74,
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(evaRed(), 0.85 * alpha),
        align: DashTextAlign.center,
        kern: 1.4
    )
}

/// External-power / charging takeover: the same winged hazard band and chamfered plate as the
/// parked banner, green-lit while the charger is attached. The caption rotates between two
/// external-power confirmations until the pack hits 100%, then it reads "charge complete".
private func drawEvaChargingBanner(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    hero: DashRect,
    pct: Int,
    parkShow: Double,
    alpha: Double
) {
    if alpha <= 0.03 {
        return
    }
    let m = ctx.metrics
    let t = evaClockNow()

    let full = pct >= 100
    let plateW = mWx(m, 300.0)
    let plateH = mHy(m, 60.0)
    let plateX = hero.midX - plateW * 0.5
    let plateY = hero.maxY - plateH + mHy(m, 4.0)

    let wingPitch = dMax(7.0, plateH * 0.46)
    let wingSlide = dRem(t * wingPitch * 0.55, wingPitch)
    evaHazardBand(
        canvas: canvas, m: m,
        x: hero.minX, y: plateY, w: hero.width, h: plateH,
        alpha: 0.92 * alpha, slide: wingSlide, stripeCol: evaGreen(), cut: mHy(m, 10.0), fillBase: false
    )

    let pulse = 0.66 + 0.34 * dSin(t * 2.2)
    let cut = mHy(m, 12.0)
    let platePath = evaPlatePath(plateX, plateY, plateW, plateH, cut)
    canvas.fillPath(path: platePath, color: rgba(10.0, 14.0, 9.0, 0.94 * alpha))
    canvas.strokePath(
        path: platePath,
        color: withAlpha(evaGreen(), 0.92 * alpha),
        lineWidth: mLine(m, 1.8),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )
    let pad = mLine(m, 3.0)
    canvas.strokePath(
        path: evaPlatePath(plateX - pad, plateY - pad, plateW + pad * 2.0, plateH + pad * 2.0, cut + pad * 0.7),
        color: withAlpha(evaGreen(), 0.30 * pulse * alpha),
        lineWidth: mLine(m, 1.0),
        cap: DashLineCap.butt,
        join: DashLineJoin.miter,
        dash: nil
    )

    let title: String
    let sub: String
    if full {
        title = "内部电源充电完毕"
        sub = "CHARGE COMPLETE"
    } else {
        let slot = toInt(dRem(t, 10.0) / 5.0)
        title = slot == 0 ? "外部电源接触没有异常" : "外接电源连接正常"
        sub = slot == 0 ? "EXTERNAL POWER OK" : "EXTERNAL LINK NORMAL"
    }

    canvas.setFontDesign(design: DashFontDesign.standard)
    canvas.drawText(
        text: title,
        x: hero.midX, y: plateY + plateH * 0.40,
        size: mSp(m, 15.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(rgba(244.0, 237.0, 228.0), alpha),
        align: DashTextAlign.center,
        kern: 0.0
    )
    canvas.setFontDesign(design: DashFontDesign.mecha)
    canvas.drawText(
        text: sub,
        x: hero.midX, y: plateY + plateH * 0.74,
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(evaGreen(), 0.85 * alpha),
        align: DashTextAlign.center,
        kern: 1.4
    )
}

private func drawEvaCell(
    canvas: DashCanvas,
    m: DashScaleMetrics,
    pal: DashThemePalette,
    cx: Double,
    topY: Double,
    label: String,
    value: String,
    unit: String,
    color: DashColor
) {
    canvas.drawText(
        text: label,
        x: cx, y: topY,
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textMuted, 0.92),
        align: DashTextAlign.center
    )
    let line = strLen(unit) > 0 ? "\(value) \(unit)" : value
    canvas.drawText(
        text: line,
        x: cx, y: topY + mHy(m, 22.0),
        size: mSp(m, 18.0),
        weight: DashFontWeight.heavy,
        color: color,
        align: DashTextAlign.center,
        monoDigits: true
    )
}


// MARK: - Custom Nitro Effect (`nitroEntry: drawEvaNitroEffect`)

/// NERV AT Field takeover, drawn full-bleed over whatever the cockpit was showing.
///
/// Stage 1 (`strobeMix`): the live cockpit stays fully visible underneath — only a red alarm strobe,
/// the edge hex locks and an "AT 力場 展開" caption fire, so the takeover does not pop in.
/// Stage 2 (`shuttleMix` / `takeoverMix`): the void backdrop dissolves in while hex cells ignite outward
/// from the screen centre, the field deploying like a barrier dropped around the rider.
/// Stage 3 (steady): the lattice holds, and a sync-ratio readout spins up past 400% then settles.
///
/// Past `takeoverMix >= 0.645` the backdrop is 100% opaque, which is what `nitroOpaqueTakeover: true`
/// promises the host so it can skip painting the base theme and save CPU.
public func drawEvaNitroEffect(
    canvas: DashCanvas,
    ctx: NitroEffectContext
) {
    let fx = ctx.fx
    if !isNitroOverlayFXVisible(fx) {
        return
    }

    let sp = ctx.screen
    let W = sp.width
    let H = sp.height
    if W < 64.0 || H < 64.0 {
        return
    }

    let stMix = dClamp(fx.strobeMix, 0.0, 1.0)
    let edMix = dClamp(fx.edgeSteadyMix, 0.0, 1.0)
    let sMix = dClamp(fx.shuttleMix, 0.0, 1.0)
    let tMix = dClamp(fx.takeoverMix, 0.0, 1.0)
    let ign = dClamp(fx.ignitionFlash, 0.0, 1.0)
    let intensity = dClamp(fx.smoothedIntensity, 0.5, 1.0)
    let now = ctx.now
    let el = fx.effectTime
    let strobeHold = dClamp(ctx.s.nitro.strobeDelaySec, 0.0, 3.0)
    let rawT = fx.didSnap ? 9.0 : dMax(0.0, el - strobeHold)

    let unit = dMin(W, H)
    let hexR = unit * 0.084
    let amber = rgba(255.0, 132.0, 28.0)
    let amberHot = rgba(255.0, 214.0, 140.0)
    let blood = rgba(226.0, 38.0, 44.0)
    let bone = rgba(255.0, 244.0, 240.0)

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))
    // ChakraPetch carries the numerals and latin labels; it has no CJK glyphs, so the Chinese
    // captions below flip back to the standard face for their two draw calls.
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // 1. Abyssal backdrop. Reaches full opacity at tMix 0.64, matching the opaque-takeover contract.
    let voidA = smoothstep(dClamp(tMix / 0.64, 0.0, 1.0))
    if voidA > 0.004 {
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
            color: rgba(10.0, 3.0, 5.0, voidA)
        )
        let coreR = unit * (0.54 + 0.08 * dSin(now * 3.1))
        canvas.drawRadialGlow(
            cx: W * 0.5,
            cy: H * 0.46,
            radius: coreR,
            innerColor: withAlpha(blood, 0.30 * voidA * intensity),
            outerColor: rgba(0.0, 0.0, 0.0, 0.0)
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: H * 0.74, width: W, height: H * 0.26),
            x1: 0.0, y1: H * 0.74, x2: 0.0, y2: H,
            colors: [withAlpha(blood, 0.0), withAlpha(blood, 0.20 * voidA)],
            locations: [0.0, 1.0]
        )
    }

    // 2. AT Field lattice. Cells ignite outward from the centre, then hold and breathe.
    let fieldA = dMax(sMix, tMix)
    if fieldA > 0.02 {
        let stepX = hexR * 1.7320508
        let stepY = hexR * 1.5
        let cxp = W * 0.5
        let cyp = H * 0.46
        let maxD = evaSqrt(cxp * cxp + cyp * cyp)
        let front = maxD * dClamp(sMix * 1.08, 0.0, 1.0)
        let band = hexR * 2.4
        let steady = smoothstep(dClamp((tMix - 0.30) / 0.55, 0.0, 1.0))
        let breathe = 0.70 + 0.30 * dSin(now * 2.4)
        let waveGain = dClamp(sMix * 1.5, 0.0, 1.0)
        // The lattice is dense, so cells are batched into two alpha buckets and stroked twice
        // instead of once per hex: a full-screen field still costs only two draw calls.
        let hotPath = DashPath()
        let dimPath = DashPath()
        var hotN = 0
        var dimN = 0
        var rowY = -hexR
        var rowIdx = 0
        while rowY < H + hexR {
            var colX = 0.0
            if rowIdx % 2 != 0 {
                colX = stepX * 0.5
            }
            while colX < W + stepX {
                let dx = colX - cxp
                let dy = rowY - cyp
                let dist = evaSqrt(dx * dx + dy * dy)
                let near = dClamp(1.0 - dAbs(dist - front) / band, 0.0, 1.0)
                // Radial falloff keeps the core incandescent and lets the corners sink into the void,
                // which is what makes it read as a barrier wrapped around the rider rather than wallpaper.
                let radial = dClamp(1.0 - dist / maxD * 1.18, 0.14, 1.0)
                let lit = dMax(near * waveGain, steady * breathe) * radial
                if lit > 0.46 {
                    hotPath.addPath(evaHexPath(colX, rowY, hexR * 0.88))
                    hotN += 1
                } else if lit > 0.10 {
                    dimPath.addPath(evaHexPath(colX, rowY, hexR * 0.88))
                    dimN += 1
                }
                colX += stepX
            }
            rowIdx += 1
            rowY += stepY
        }
        if dimN > 0 {
            canvas.strokePath(
                path: dimPath,
                color: withAlpha(amber, dClamp(0.26 * fieldA * intensity, 0.0, 1.0)),
                lineWidth: dMax(1.0, unit * 0.0024),
                cap: DashLineCap.round,
                join: DashLineJoin.miter,
                dash: nil
            )
        }
        if hotN > 0 {
            canvas.strokePath(
                path: hotPath,
                color: withAlpha(amberHot, dClamp(0.90 * fieldA * intensity, 0.0, 1.0)),
                lineWidth: dMax(1.0, unit * 0.0030),
                cap: DashLineCap.round,
                join: DashLineJoin.miter,
                dash: nil
            )
        }
    }

    // 2b. Core bloom re-lit above the lattice so the numeral sits in a pocket of light,
    //     plus edge vignetting that pulls the corners back into the void.
    if voidA > 0.004 {
        canvas.drawRadialGlow(
            cx: W * 0.5,
            cy: H * 0.40,
            radius: unit * 0.60,
            innerColor: withAlpha(blood, 0.26 * voidA * intensity),
            outerColor: rgba(0.0, 0.0, 0.0, 0.0)
        )
        let vig = 0.55 * voidA
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H * 0.16),
            x1: 0.0, y1: 0.0, x2: 0.0, y2: H * 0.16,
            colors: [rgba(6.0, 2.0, 4.0, vig), rgba(6.0, 2.0, 4.0, 0.0)],
            locations: [0.0, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: H * 0.86, width: W, height: H * 0.14),
            x1: 0.0, y1: H * 0.86, x2: 0.0, y2: H,
            colors: [rgba(6.0, 2.0, 4.0, 0.0), rgba(6.0, 2.0, 4.0, vig)],
            locations: [0.0, 1.0]
        )
    }

    // 3. Standing AT Field rails on both bezels, locking in as the field deploys.
    if edMix > 0.02 {
        let railW = unit * 0.032
        let railA = dClamp(0.78 * edMix * intensity, 0.0, 1.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: railW, height: H),
            x1: 0.0, y1: 0.0, x2: railW, y2: 0.0,
            colors: [
                withAlpha(amberHot, railA),
                withAlpha(amber, railA * 0.46),
                withAlpha(amber, 0.0)
            ],
            locations: [0.0, 0.34, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: W - railW, y: 0.0, width: railW, height: H),
            x1: W, y1: 0.0, x2: W - railW, y2: 0.0,
            colors: [
                withAlpha(amberHot, railA),
                withAlpha(amber, railA * 0.46),
                withAlpha(amber, 0.0)
            ],
            locations: [0.0, 0.34, 1.0]
        )
        canvas.drawLine(
            x1: railW * 0.34, y1: 0.0, x2: railW * 0.34, y2: H,
            color: withAlpha(bone, 0.55 * railA),
            width: dMax(1.0, unit * 0.0022),
            cap: DashLineCap.butt
        )
        canvas.drawLine(
            x1: W - railW * 0.34, y1: 0.0, x2: W - railW * 0.34, y2: H,
            color: withAlpha(bone, 0.55 * railA),
            width: dMax(1.0, unit * 0.0022),
            cap: DashLineCap.butt
        )
    }

    // 4. Sync-ratio breakout: the numeral spins up and overshoots 400%, then settles.
    let readoutA = smoothstep(dClamp((tMix - 0.26) / 0.32, 0.0, 1.0))
    if readoutA > 0.01 {
        let ramp = smoothstep(dClamp(rawT / 0.85, 0.0, 1.0))
        let syncVal = roundInt(400.0 * ramp)
        let settle = dClamp((rawT - 0.85) / 0.40, 0.0, 1.0)
        let jitter = (1.0 - settle) * unit * 0.006
        // Shake stepped off the shuttle phase (~3.4 Hz) so 15 fps still resolves it; the old
        // 47 / 39 rad/s pair landed barely two frames per cycle and read as random noise.
        let wobble = ctx.fx.shuttlePhase * 6.283185307179586
        let jx = jitter * dSin(wobble)
        let jy = jitter * dSin(wobble + 1.9)
        let bigSize = H * 0.300
        let bigY = H * 0.374 + jy

        canvas.drawText(
            text: "NERV // AT FIELD DEPLOYED",
            x: W * 0.5,
            y: H * 0.168,
            size: H * 0.036,
            weight: DashFontWeight.bold,
            color: withAlpha(amberHot, 0.78 * readoutA),
            align: DashTextAlign.center
        )

        // Chromatic tear: a red ghost sits a hair to the right of the real numeral.
        canvas.drawText(
            text: "\(syncVal)%",
            x: W * 0.5 + jx + bigSize * 0.028,
            y: bigY,
            size: bigSize,
            weight: DashFontWeight.heavy,
            color: withAlpha(blood, 0.44 * readoutA),
            align: DashTextAlign.center,
            monoDigits: true
        )
        canvas.drawText(
            text: "\(syncVal)%",
            x: W * 0.5 + jx,
            y: bigY,
            size: bigSize,
            weight: DashFontWeight.heavy,
            color: withAlpha(bone, 0.96 * readoutA),
            align: DashTextAlign.center,
            monoDigits: true,
            glowColor: withAlpha(blood, 0.55 * readoutA)
        )

        canvas.setFontDesign(design: DashFontDesign.standard)
        canvas.drawText(
            text: "同步率 突破",
            x: W * 0.5,
            y: H * 0.648,
            size: H * 0.046,
            weight: DashFontWeight.heavy,
            color: withAlpha(amberHot, 0.95 * readoutA),
            align: DashTextAlign.center,
            kern: 1.5
        )
        canvas.setFontDesign(design: DashFontDesign.mecha)
    }

    // 5. Bottom read-outs: live speed on the left, a 0..400 sync scale on the right.
    let hudA = smoothstep(dClamp((tMix - 0.62) / 0.26, 0.0, 1.0))
    if hudA > 0.01 {
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: H * 0.55, width: W, height: H * 0.45),
            x1: 0.0, y1: H * 0.55, x2: 0.0, y2: H,
            colors: [rgba(0.0, 0.0, 0.0, 0.0), rgba(6.0, 2.0, 4.0, 0.78 * hudA)],
            locations: [0.0, 1.0]
        )
        let spdText = "\(roundInt(ctx.s.speedKmh))"
        canvas.drawText(
            text: spdText,
            x: W * 0.075,
            y: H * 0.775,
            size: H * 0.155,
            weight: DashFontWeight.heavy,
            color: withAlpha(bone, 0.94 * hudA),
            align: DashTextAlign.left,
            monoDigits: true,
            glowColor: withAlpha(amber, 0.32 * hudA)
        )
        canvas.drawText(
            text: "KM/H",
            x: W * 0.075,
            y: H * 0.905,
            size: H * 0.034,
            weight: DashFontWeight.bold,
            color: withAlpha(amber, 0.80 * hudA),
            align: DashTextAlign.left
        )

        let scaleX = W * 0.60
        let scaleW = W * 0.325
        let scaleY = H * 0.80
        let tickA = 0.85 * hudA
        canvas.drawLine(
            x1: scaleX, y1: scaleY, x2: scaleX + scaleW, y2: scaleY,
            color: withAlpha(amber, 0.42 * tickA),
            width: dMax(1.0, unit * 0.0022),
            cap: DashLineCap.butt
        )
        var tick = 0
        while tick < 5 {
            let tx = scaleX + scaleW * (toDouble(tick) / 4.0)
            let th = (tick == 4) ? H * 0.042 : H * 0.026
            canvas.drawLine(
                x1: tx, y1: scaleY - th, x2: tx, y2: scaleY,
                color: withAlpha(tick == 4 ? amberHot : amber, tickA),
                width: dMax(1.0, unit * 0.0022),
                cap: DashLineCap.butt
            )
            tick += 1
        }
        canvas.drawText(
            text: "0",
            x: scaleX, y: scaleY + H * 0.030,
            size: H * 0.030, weight: DashFontWeight.bold,
            color: withAlpha(amber, 0.72 * hudA), align: DashTextAlign.center
        )
        canvas.drawText(
            text: "400",
            x: scaleX + scaleW, y: scaleY + H * 0.030,
            size: H * 0.030, weight: DashFontWeight.bold,
            color: withAlpha(amberHot, 0.86 * hudA), align: DashTextAlign.center
        )
        // Needle pinned at the 400 stop: the field is already past its rated ceiling.
        let needleA = 0.55 + 0.45 * dSin(now * 5.6)
        canvas.drawLine(
            x1: scaleX + scaleW, y1: scaleY - H * 0.058,
            x2: scaleX + scaleW, y2: scaleY + H * 0.006,
            color: withAlpha(blood, dClamp(needleA * hudA, 0.0, 1.0)),
            width: dMax(2.0, unit * 0.0045),
            cap: DashLineCap.round
        )
    }

    // 6. Stage 1 alarm: a hazard placard drops in at the top of the screen and the cockpit keeps
    //    running underneath. Captions live inside the placard so they never fight the speed readout.
    if stMix > 0.02 {
        // Alarm strobe now rides the engine's own phase (3.6 -> 4.8 Hz, stepped so it stays
        // alias-free at both 15 and 30 fps) instead of a free-running sin(effectTime).
        let beat = dClamp(dSin(ctx.fx.strobePhase * 6.283185307179586) * 0.5 + 0.5, 0.0, 1.0)
        let strobe = 0.35 + 0.65 * beat
        let fade = stMix * stMix
        let bandH = H * 0.196
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
            color: rgba(170.0, 12.0, 18.0, 0.18 * stMix * strobe * intensity)
        )
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: bandH),
            color: rgba(8.0, 4.0, 6.0, 0.90 * fade)
        )
        evaHazardBand(
            canvas: canvas, m: ctx.metrics,
            x: 0.0, y: 0.0, w: W, h: bandH,
            alpha: 0.58 * fade * strobe
        )
        canvas.setFontDesign(design: DashFontDesign.standard)
        canvas.drawText(
            text: "AT 力場 · 展開",
            x: W * 0.5,
            y: bandH * 0.78,
            size: H * 0.054,
            weight: DashFontWeight.heavy,
            color: withAlpha(bone, 0.98 * fade * strobe),
            align: DashTextAlign.center,
            glowColor: withAlpha(rgba(8.0, 3.0, 5.0), 0.85 * fade)
        )
        canvas.setFontDesign(design: DashFontDesign.mecha)
        canvas.drawText(
            text: "SYNC RATIO OVERRIDE",
            x: W * 0.5,
            y: H * 0.962,
            size: H * 0.026,
            weight: DashFontWeight.bold,
            color: withAlpha(amberHot, 0.86 * fade * strobe),
            align: DashTextAlign.center
        )
    }

    // 7. Ignition flash on entry: one hard white-orange blink, gone in a few frames.
    if ign > 0.02 {
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
            color: rgba(255.0, 96.0, 68.0, dClamp(0.66 * ign, 0.0, 0.74))
        )
    }

    canvas.restore()
}
