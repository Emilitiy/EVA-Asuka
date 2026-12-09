// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// @ninebot-theme
// id: misport
// swiftCase: miSport
// kotlinCase: MI_SPORT
// tier: official
// order: 150
// name: MiSport
// shortTag: 无框光域座舱
// subtitle: 下半档位光晕变色 · 弧形滚动速度尺 · 双向无极功率条 · 点阵氮气
// description: 纯黑无框极简座舱：上半纯黑高对比、下半地平线氛围与斜纹碳纤光晕随实车档位丝滑扫屏变色，中央宽体巨幅车速配双侧内弯滚动速度标尺与双向零点无极水平功率条，导航自动切换左侧全高大屏地图与右下角精简车况，支持自定义静态壁纸并保留底部档位氛围光晕与换挡光翼，内置点阵透视流光专属氮气特效。
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// appearance: dark
// brands: all
// screens: all
// tags: scifi, racing, navigation
// entry: drawMiSportTheme
// nitroEntry: drawMiSportNitro
// nitroOpaqueTakeover: false
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: false
// usesGear: true
// customWallpaper: true

// MARK: - Official Dynamic Theme: MiSport (Pure-Black Top + Bottom Gear-Driven Horizon Glow)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Design Architecture:
//   - Pure OLED black frameless cockpit (`#000000`) keeping the entire upper half pitch-black for razor-sharp
//     speedometer legibility, while ONLY the lower horizon dome & diagonal carbon-fiber weave glow in the active
//     gear's signature color — zero side light bars, zero upper background wash.
//   - Smooth Bottom-Horizon Gear-Shift Transition FX (`0.00..0.78s` driven by `ReactiveThemeState` gear bus):
//     strictly confined to the lower horizon zone (`y <= botLineY`, fading smoothly to 0% before mid-screen),
//     the departing gear's horizon glow & carbon weave wipe seamlessly into the arriving gear's color behind
//     twin bottom-anchored tapered slanted light wings, gliding horizon plasma flares, an expanding elliptical
//     horizon shockwave arc, and a bottom hairline ignition streak.
//   - Two automatic layout modes driven purely by `ctx.screen`:
//       1) Cruise Mode (No Navigation):
//          - Clean / Full-Screen (`floatingAnchor == .none` — ZEEHO 6.2"/AE3, Clean Full, Phone Full):
//            Symmetric 3-column EV cockpit centered on `W * 0.5` with minimalist top bar & bottom hairline.
//          - Keepout-Aware (`floatingAnchor != .none` — Ninebot 4.3"/5"/7"):
//            Speed + dual curved scrolling speed brackets stay strictly centered at `W * 0.5` (no left shift!)
//            while cleanly clearing top & floating native overlays; mirrored Trip/Battery & Bidirectional Power/G
//            wings share the full-width middle band and Clock + Frameless 17.5pt TPMS anchor the bottom hairline.
//       2) Navigation Mode (Unified Across Ninebot & ZEEHO):
//          - Full-height wide Amap Navigation Viewport on the LEFT (`~65–72%` width, mirrored right on top-left keepout).
//          - Essential Vehicle Telemetry Panel anchored in the lower-right corner area (below native overlay on Ninebot):
//            Big Speed, Power + Bidirectional Stepless Bar, Battery + SOC Bar, and Frameless 2-Row TPMS (no `bar`).
//   - Custom Nitro Effect (`drawMiSportNitro`, `nitroOpaqueTakeover: false`):
//          36 wide-field perspective warp streaks + pulsing perspective dot-matrix with stretched comet tails
//          centered cleanly behind the speedometer.

private struct MiSportGearDomain {
    let horizonColor: DashColor
    let auraColor: DashColor
    let accentColor: DashColor
    let pointerColor: DashColor
    let modeText: String
}

private struct MiSportStyle {
    let horizonGlow: DashColor
    let auraColor: DashColor
    let accentColor: DashColor
    let pointerColor: DashColor
    let prevAuraColor: DashColor
    let prevHorizonColor: DashColor
    let prevAccentColor: DashColor
    let nextAuraColor: DashColor
    let nextHorizonColor: DashColor
    let nextAccentColor: DashColor
    let isShifting: Bool
    let shiftRaw: Double
    let shiftDir: Int
    let shiftPulse: Double
    let modeText: String
    let modeColor: DashColor
    let isLowSoc: Bool
    let isRegen: Bool
    let lowPulse: Double
}

private func fwPeriodicRad(now: Double, periodSec: Double) -> Double {
    let cyc = dRem(dAbs(now), periodSec)
    return (cyc / periodSec) * DASH_PI * 2.0
}

private func fwEaseOutCubic(_ t: Double) -> Double {
    let u = 1.0 - dClamp(t, 0.0, 1.0)
    return 1.0 - u * u * u
}

private func fwSqrt(_ x: Double) -> Double {
    if x <= 0.0 {
        return 0.0
    }
    var g = x > 1.0 ? x * 0.5 : 1.0
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    return g
}

private func fwFillRoundedRect(
    canvas: DashCanvas,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    radius: Double,
    color: DashColor
) {
    if w <= 0.2 || h <= 0.2 {
        return
    }
    let cr = dClamp(radius, 0.0, dMin(w, h) * 0.5)
    let p = DashPath()
    p.addRoundedRect(DashRect(x: x, y: y, width: w, height: h), cr)
    canvas.fillPath(path: p, color: color)
}

private func fwStrokeRoundedRect(
    canvas: DashCanvas,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    radius: Double,
    color: DashColor,
    lineWidth: Double
) {
    if w <= 0.2 || h <= 0.2 {
        return
    }
    let cr = dClamp(radius, 0.0, dMin(w, h) * 0.5)
    let p = DashPath()
    p.addRoundedRect(DashRect(x: x, y: y, width: w, height: h), cr)
    canvas.strokePath(path: p, color: color, lineWidth: lineWidth, cap: DashLineCap.round, join: DashLineJoin.round)
}

private func fwStrokeCircle(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    radius: Double,
    color: DashColor,
    lineWidth: Double
) {
    canvas.drawArc(
        cx: cx,
        cy: cy,
        radius: radius,
        startDeg: 0.0,
        endDeg: 360.0,
        color: color,
        lineWidth: lineWidth,
        cap: DashLineCap.butt
    )
}

private func fwDrawWideText(
    canvas: DashCanvas,
    text: String,
    x: Double,
    y: Double,
    stretchX: Double,
    size: Double,
    weight: DashFontWeight,
    color: DashColor,
    align: DashTextAlign,
    monoDigits: Bool,
    glowColor: DashColor? = nil
) {
    canvas.save()
    canvas.translate(dx: x, dy: y)
    canvas.scale(sx: stretchX, sy: 1.0)
    canvas.drawText(
        text: text,
        x: 0.0,
        y: 0.0,
        size: size,
        weight: weight,
        color: color,
        align: align,
        monoDigits: monoDigits,
        glowColor: glowColor
    )
    canvas.restore()
}

private func fwResolveGearDomain(label: String) -> MiSportGearDomain {
    if label == "A" {
        return MiSportGearDomain(
            horizonColor: rgba(82.0, 178.0, 248.0),
            auraColor: rgba(56.0, 146.0, 232.0),
            accentColor: rgba(124.0, 212.0, 255.0),
            pointerColor: rgba(154.0, 224.0, 255.0),
            modeText: "助力 · A"
        )
    } else if label == "E" {
        return MiSportGearDomain(
            horizonColor: rgba(20.0, 198.0, 108.0),
            auraColor: rgba(16.0, 156.0, 86.0),
            accentColor: rgba(52.0, 238.0, 142.0),
            pointerColor: rgba(52.0, 238.0, 142.0),
            modeText: "经济 · E"
        )
    } else if label == "D" || label == "N" || label == "1" || label == "2" {
        let mTxt = label == "D" ? "舒适 · D" : (label == "N" ? "空挡 · N" : "\(label) 挡")
        return MiSportGearDomain(
            horizonColor: rgba(26.0, 118.0, 244.0),
            auraColor: rgba(22.0, 96.0, 216.0),
            accentColor: rgba(72.0, 168.0, 255.0),
            pointerColor: rgba(96.0, 186.0, 255.0),
            modeText: mTxt
        )
    } else if label == "X1" {
        return MiSportGearDomain(
            horizonColor: rgba(252.0, 110.0, 24.0),
            auraColor: rgba(214.0, 72.0, 16.0),
            accentColor: rgba(255.0, 152.0, 56.0),
            pointerColor: rgba(255.0, 148.0, 48.0),
            modeText: "赛道 · X1"
        )
    } else if label == "X2" {
        return MiSportGearDomain(
            horizonColor: rgba(176.0, 46.0, 255.0),
            auraColor: rgba(128.0, 28.0, 224.0),
            accentColor: rgba(208.0, 108.0, 255.0),
            pointerColor: rgba(214.0, 118.0, 255.0),
            modeText: "狂暴 · X2"
        )
    } else if label == "R" {
        return MiSportGearDomain(
            horizonColor: rgba(242.0, 162.0, 24.0),
            auraColor: rgba(192.0, 118.0, 16.0),
            accentColor: rgba(255.0, 194.0, 62.0),
            pointerColor: rgba(255.0, 194.0, 62.0),
            modeText: "倒挡 · R"
        )
    }
    let mTxt = label == "S" ? "运动 · S" : (label.isEmpty ? "运动" : "\(label) 挡")
    return MiSportGearDomain(
        horizonColor: rgba(224.0, 28.0, 42.0),
        auraColor: rgba(178.0, 20.0, 36.0),
        accentColor: rgba(255.0, 78.0, 82.0),
        pointerColor: rgba(255.0, 59.0, 48.0),
        modeText: mTxt
    )
}

private func fwResolveStyle(ctx: DashThemeContext) -> MiSportStyle {
    let batPct = ctx.battery.percent
    let isLowSoc = batPct != nil && (batPct ?? 100) <= 18
    let outF = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let regF = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
    let isRegen = regF > 0.03 && regF > outF + 0.01
    let gearOn = ctx.fx.gearMix > 0.15
    let gLab = gearOn ? ctx.effectiveGear.label : ""
    let nitroMix = dClamp(ctx.fx.nitroMix, 0.0, 1.0)

    let lowPulse = isLowSoc
        ? (0.52 + 0.48 * (0.5 + 0.5 * dSin(fwPeriodicRad(now: ctx.now, periodSec: 0.95))))
        : 1.0

    let flameRed = rgba(224.0, 28.0, 42.0)
    let gulfBlue = rgba(26.0, 118.0, 244.0)
    let auroraGreen = rgba(20.0, 198.0, 108.0)
    let nitroScheme = resolveNitroColorScheme(colorId: ctx.s.nitro.colorId)

    var baseHorizon = flameRed
    var baseAura = rgba(178.0, 20.0, 36.0)
    var baseAccent = rgba(255.0, 78.0, 82.0)
    var basePointer = rgba(255.0, 59.0, 48.0)
    var prevAuraColor = rgba(178.0, 20.0, 36.0)
    var prevHorizonColor = flameRed
    var prevAccentColor = rgba(255.0, 78.0, 82.0)
    var nextAuraColor = rgba(178.0, 20.0, 36.0)
    var nextHorizonColor = flameRed
    var nextAccentColor = rgba(255.0, 78.0, 82.0)
    var isShifting = false
    var shiftRaw = 1.0
    var shiftDir = 0
    var shiftPulse = 0.0
    var modeText = "运动"
    var modeColor = rgba(255.0, 78.0, 82.0)

    if gearOn {
        let currDom = fwResolveGearDomain(label: gLab)
        let prevLab = ctx.fx.previousGearLabel.isEmpty ? gLab : ctx.fx.previousGearLabel
        let prevDom = fwResolveGearDomain(label: prevLab)
        let elapsed = ctx.fx.gearShiftElapsedSec
        let activeShift = (prevLab != gLab) && elapsed >= 0.0 && elapsed < 0.78

        isShifting = activeShift
        shiftRaw = activeShift ? dClamp(elapsed / 0.72, 0.0, 1.0) : 1.0
        shiftDir = activeShift ? ctx.fx.gearShiftDirection : 0
        shiftPulse = activeShift ? dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0) : 0.0
        let morph = activeShift ? smoothstep(shiftRaw) : 1.0

        prevAuraColor = prevDom.auraColor
        prevHorizonColor = prevDom.horizonColor
        prevAccentColor = prevDom.accentColor
        nextAuraColor = currDom.auraColor
        nextHorizonColor = currDom.horizonColor
        nextAccentColor = currDom.accentColor

        baseHorizon = mixColor(prevDom.horizonColor, currDom.horizonColor, morph)
        baseAura = mixColor(prevDom.auraColor, currDom.auraColor, morph)
        baseAccent = mixColor(prevDom.accentColor, currDom.accentColor, morph)
        basePointer = mixColor(prevDom.pointerColor, currDom.pointerColor, morph)
        modeText = currDom.modeText
        modeColor = currDom.accentColor

        // Subtle emerald shimmer kiss during regen without overriding the gear's signature background identity
        if isRegen && !activeShift {
            let regKiss = dClamp(regF * 0.35, 0.08, 0.24)
            baseHorizon = mixColor(baseHorizon, auroraGreen, regKiss)
            baseAura = mixColor(baseAura, auroraGreen, regKiss * 0.8)
        }
    } else if isRegen {
        baseHorizon = auroraGreen
        baseAura = rgba(16.0, 156.0, 86.0)
        baseAccent = rgba(52.0, 238.0, 142.0)
        basePointer = rgba(52.0, 238.0, 142.0)
        modeText = "回收"
        modeColor = rgba(52.0, 238.0, 142.0)
    } else if !ctx.signals.hasBLEMode {
        let heat = smoothstep(dClamp(ctx.fx.speedFrac * 1.1, 0.0, 1.0))
        baseHorizon = mixColor(gulfBlue, flameRed, heat * 0.55)
        baseAura = mixColor(rgba(22.0, 96.0, 216.0), rgba(178.0, 20.0, 36.0), heat * 0.50)
        baseAccent = mixColor(rgba(72.0, 168.0, 255.0), rgba(255.0, 96.0, 86.0), heat * 0.45)
        basePointer = baseAccent
        modeText = ctx.s.isSimulated ? "模拟" : "GPS"
        modeColor = rgba(72.0, 168.0, 255.0)
    } else {
        let heat = smoothstep(dClamp(dMax(ctx.fx.speedFrac * 1.15, outF * 1.25), 0.0, 1.0))
        baseHorizon = mixColor(gulfBlue, flameRed, dClamp(0.45 + 0.55 * heat, 0.0, 1.0))
        baseAura = mixColor(rgba(22.0, 96.0, 216.0), rgba(178.0, 20.0, 36.0), dClamp(0.45 + 0.55 * heat, 0.0, 1.0))
        baseAccent = outF >= 0.45 || ctx.fx.speedFrac >= 0.55 ? rgba(255.0, 78.0, 82.0) : rgba(72.0, 168.0, 255.0)
        basePointer = outF >= 0.45 || ctx.fx.speedFrac >= 0.55 ? rgba(255.0, 59.0, 48.0) : rgba(96.0, 186.0, 255.0)
        modeText = outF >= 0.45 || ctx.fx.speedFrac >= 0.55 ? "运动" : "巡航"
        modeColor = baseAccent
    }

    if isLowSoc {
        baseHorizon = rgba(232.0, 32.0, 42.0)
        baseAura = rgba(188.0, 22.0, 34.0)
        basePointer = rgba(255.0, 69.0, 58.0)
        modeText = "低电"
        modeColor = rgba(255.0, 69.0, 58.0)
    }

    let horizonGlow = nitroMix > 0.02 ? mixColor(baseHorizon, nitroScheme.speedGlow, nitroMix * 0.72) : baseHorizon
    let auraColor = nitroMix > 0.02 ? mixColor(baseAura, nitroScheme.strobeBloomDark, nitroMix * 0.78) : baseAura
    let accentColor = nitroMix > 0.02 ? mixColor(baseAccent, nitroScheme.speedGlow, nitroMix * 0.75) : baseAccent

    return MiSportStyle(
        horizonGlow: horizonGlow,
        auraColor: auraColor,
        accentColor: accentColor,
        pointerColor: basePointer,
        prevAuraColor: prevAuraColor,
        prevHorizonColor: prevHorizonColor,
        prevAccentColor: prevAccentColor,
        nextAuraColor: nextAuraColor,
        nextHorizonColor: nextHorizonColor,
        nextAccentColor: nextAccentColor,
        isShifting: isShifting,
        shiftRaw: shiftRaw,
        shiftDir: shiftDir,
        shiftPulse: shiftPulse,
        modeText: modeText,
        modeColor: modeColor,
        isLowSoc: isLowSoc,
        isRegen: isRegen,
        lowPulse: lowPulse
    )
}

private func fwMakePalette(st: MiSportStyle) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(0.0, 0.0, 0.0),
        surfaceFill: rgba(14.0, 18.0, 26.0),
        surfaceStroke: rgba(255.0, 255.0, 255.0, 0.14),
        trackFill: rgba(60.0, 70.0, 88.0, 0.90),
        textPrimary: rgba(255.0, 255.0, 255.0),
        textSecondary: rgba(214.0, 226.0, 240.0),
        textMuted: rgba(138.0, 156.0, 178.0),
        accentPrimary: st.accentColor,
        accentSecondary: st.modeColor,
        accentWarn: rgba(255.0, 184.0, 77.0),
        accentDanger: rgba(255.0, 69.0, 58.0),
        accentRegen: rgba(52.0, 238.0, 142.0)
    )
}

// ============================================================================
// 1. Full-Screen Gear-Driven Chromatic Atmosphere & Shift Transition FX
//    (Zero side light bars — pure edge-to-edge ambient depth & liquid wavefronts)
// ============================================================================

private func fwDrawSlantedHorizonWing(
    canvas: DashCanvas,
    topX: Double,
    botX: Double,
    waveTop: Double,
    waveBot: Double,
    trailSign: Double,
    bandW: Double,
    coreColor: DashColor,
    fade: Double,
    u: Double
) {
    if fade <= 0.02 || waveBot <= waveTop + 6.0 {
        return
    }

    // 1. Soft bottom-anchored slanted plume fading smoothly to 0% alpha upward into pure black
    let ribbon = DashPath()
    ribbon.moveTo(topX, waveTop)
    ribbon.lineTo(botX, waveBot)
    ribbon.lineTo(botX + trailSign * bandW, waveBot)
    ribbon.lineTo(topX + trailSign * bandW * 0.72, waveTop)
    ribbon.close()

    canvas.save()
    canvas.clipPath(path: ribbon, evenOdd: false)
    let minX = dMin(dMin(topX, botX), dMin(topX + trailSign * bandW, botX + trailSign * bandW))
    let maxX = dMax(dMax(topX, botX), dMax(topX + trailSign * bandW, botX + trailSign * bandW))
    canvas.fillLinearGradient(
        rect: DashRect(x: minX, y: waveTop, width: dMax(2.0, maxX - minX), height: waveBot - waveTop),
        x1: (minX + maxX) * 0.5,
        y1: waveTop,
        x2: (minX + maxX) * 0.5,
        y2: waveBot,
        colors: [
            withAlpha(coreColor, 0.0),
            withAlpha(coreColor, 0.14 * fade),
            withAlpha(coreColor, 0.44 * fade)
        ],
        locations: [0.0, 0.48, 1.0]
    )
    canvas.restore()

    // 2. Tapered luminous wavefront blade (vivid at bottom hairline, tapering smoothly to 0% at waveTop)
    let halfBase = dMax(1.6, 2.6 * u)
    let blade = DashPath()
    blade.moveTo(topX, waveTop)
    blade.lineTo(botX + halfBase, waveBot)
    blade.lineTo(botX - halfBase, waveBot)
    blade.close()

    let specCol = mixColor(coreColor, rgba(255.0, 255.0, 255.0), 0.55)
    canvas.save()
    canvas.clipPath(path: blade, evenOdd: false)
    let bMinX = dMin(topX, botX - halfBase) - 1.0
    let bMaxX = dMax(topX, botX + halfBase) + 1.0
    canvas.fillLinearGradient(
        rect: DashRect(x: bMinX, y: waveTop, width: dMax(2.0, bMaxX - bMinX), height: waveBot - waveTop),
        x1: botX,
        y1: waveTop,
        x2: botX,
        y2: waveBot,
        colors: [
            withAlpha(specCol, 0.0),
            withAlpha(specCol, 0.34 * fade),
            withAlpha(specCol, 0.88 * fade)
        ],
        locations: [0.0, 0.45, 1.0]
    )
    canvas.restore()

    // 3. Gliding plasma contact bloom anchored right along the bottom hairline
    let flareR = dMax(22.0, 38.0 * u)
    canvas.save()
    canvas.clipRect(rect: DashRect(x: botX - flareR * 1.6, y: waveTop, width: flareR * 3.2, height: waveBot - waveTop))
    canvas.translate(dx: botX, dy: waveBot)
    canvas.scale(sx: 1.45, sy: 0.55)
    canvas.drawRadialGlow(
        cx: 0.0,
        cy: 0.0,
        radius: flareR,
        innerColor: withAlpha(specCol, 0.62 * fade),
        outerColor: withAlpha(coreColor, 0.0)
    )
    canvas.restore()
}

private func fwDrawGearShiftLayer(
    canvas: DashCanvas,
    W: Double,
    H: Double,
    horizonCeilingY: Double,
    botLineY: Double,
    workY1: Double,
    navEase: Double,
    floatingAnchor: KeepoutAnchor,
    pal: DashThemePalette,
    st: MiSportStyle,
    breath: Double,
    u: Double,
    hasWallpaper: Bool
) {
    // Upper half remains 100% pure OLED black (`#000000`) or user custom wallpaper; ONLY the bottom horizon dome & carbon weave carry gear color
    let navGlowAlpha = 1.0 - navEase * 0.62
    if navGlowAlpha <= 0.04 {
        return
    }
    let glowBotY = dLerp(botLineY, workY1, navEase)
    let glowMidX = dLerp(W * 0.5, floatingAnchor == KeepoutAnchor.topLeft ? (W * 0.16) : (W * 0.84), navEase)
    let ceilY = dClamp(horizonCeilingY, 0.0, dMax(0.0, glowBotY - 36.0))
    let clipHorizon = DashRect(x: 0.0, y: ceilY, width: W, height: dMax(24.0, glowBotY - ceilY))
    let basePulse = st.lowPulse * navGlowAlpha

    if !st.isShifting {
        fwDrawHorizonCarbonGlow(
            canvas: canvas,
            clipRect: clipHorizon,
            midX: glowMidX,
            botLineY: glowBotY,
            glowCol: st.horizonGlow,
            pulse: basePulse,
            breath: breath,
            shiftBoost: 0.0,
            u: u,
            hasWallpaper: hasWallpaper
        )
        return
    }

    let t = dClamp(st.shiftRaw, 0.0, 1.0)
    let eased = fwEaseOutCubic(t)
    let fade = dSin(t * DASH_PI)
    let isDownshift = st.shiftDir < 0
    let halfW = glowMidX
    let glowR = dMax(118.0 * u, dMin(W * 0.38, glowBotY * 0.74))
    let waveH = dMin(clipHorizon.height * 0.98, glowR * 0.80)
    let waveTop = dMax(ceilY, glowBotY - waveH)
    let slant = waveH * 0.26
    let maxSpan = dMax(halfW, W - halfW) + slant + 18.0 * u
    let offset = isDownshift ? dLerp(maxSpan, -slant, eased) : dLerp(-slant, maxSpan, eased)

    // Non-crossing symmetric slanted horizon wavefront coordinates (strictly inside `waveTop..glowBotY`, clear of keepouts)
    let rTopX = halfW + dMax(0.0, offset + slant)
    let rBotX = halfW + dMax(0.0, offset - slant)
    let lTopX = halfW - dMax(0.0, offset + slant)
    let lBotX = halfW - dMax(0.0, offset - slant)

    let preBlend = 0.12 * eased
    let departCol = mixColor(st.prevHorizonColor, st.nextHorizonColor, preBlend)

    if !hasWallpaper {
        // 1. Departing gear's bottom horizon glow & carbon weave (unswept zone)
        fwDrawHorizonCarbonGlow(
            canvas: canvas,
            clipRect: clipHorizon,
            midX: glowMidX,
            botLineY: glowBotY,
            glowCol: departCol,
            pulse: basePulse,
            breath: breath,
            shiftBoost: 0.0,
            u: u,
            hasWallpaper: false
        )

        // 2. Arriving gear's bottom horizon glow & carbon weave cleanly wiping along the slanted horizon wavefront
        if !isDownshift {
            if rTopX > lTopX + 0.5 || rBotX > lBotX + 0.5 {
                let centerPoly = DashPath()
                centerPoly.moveTo(lTopX, waveTop)
                centerPoly.lineTo(rTopX, waveTop)
                centerPoly.lineTo(rBotX, glowBotY)
                centerPoly.lineTo(lBotX, glowBotY)
                centerPoly.close()
                canvas.save()
                canvas.clipPath(path: centerPoly, evenOdd: false)
                canvas.fillRect(rect: clipHorizon, color: pal.bgPrimary)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: false
                )
                canvas.restore()
            }
        } else if lTopX >= halfW - 1.0 && lBotX >= halfW - 1.0 {
            canvas.fillRect(rect: clipHorizon, color: pal.bgPrimary)
            fwDrawHorizonCarbonGlow(
                canvas: canvas,
                clipRect: clipHorizon,
                midX: glowMidX,
                botLineY: glowBotY,
                glowCol: st.nextHorizonColor,
                pulse: basePulse,
                breath: breath,
                shiftBoost: fade,
                u: u,
                hasWallpaper: false
            )
        } else {
            if lTopX > 0.5 || lBotX > 0.5 {
                let leftPoly = DashPath()
                leftPoly.moveTo(0.0, waveTop)
                leftPoly.lineTo(lTopX, waveTop)
                leftPoly.lineTo(lBotX, glowBotY)
                leftPoly.lineTo(0.0, glowBotY)
                leftPoly.close()
                canvas.save()
                canvas.clipPath(path: leftPoly, evenOdd: false)
                canvas.fillRect(rect: clipHorizon, color: pal.bgPrimary)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: false
                )
                canvas.restore()
            }
            if rTopX < W - 0.5 || rBotX < W - 0.5 {
                let rightPoly = DashPath()
                rightPoly.moveTo(rTopX, waveTop)
                rightPoly.lineTo(W, waveTop)
                rightPoly.lineTo(W, glowBotY)
                rightPoly.lineTo(rBotX, glowBotY)
                rightPoly.close()
                canvas.save()
                canvas.clipPath(path: rightPoly, evenOdd: false)
                canvas.fillRect(rect: clipHorizon, color: pal.bgPrimary)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: false
                )
                canvas.restore()
            }
        }
    } else {
        // Wallpaper-safe non-overlapping polygonal cross-wipe (zero opaque black fills over user wallpaper!)
        if !isDownshift {
            if lTopX > 0.5 || lBotX > 0.5 {
                let leftPoly = DashPath()
                leftPoly.moveTo(0.0, waveTop)
                leftPoly.lineTo(lTopX, waveTop)
                leftPoly.lineTo(lBotX, glowBotY)
                leftPoly.lineTo(0.0, glowBotY)
                leftPoly.close()
                canvas.save()
                canvas.clipPath(path: leftPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: departCol,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: 0.0,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
            if rTopX < W - 0.5 || rBotX < W - 0.5 {
                let rightPoly = DashPath()
                rightPoly.moveTo(rTopX, waveTop)
                rightPoly.lineTo(W, waveTop)
                rightPoly.lineTo(W, glowBotY)
                rightPoly.lineTo(rBotX, glowBotY)
                rightPoly.close()
                canvas.save()
                canvas.clipPath(path: rightPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: departCol,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: 0.0,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
            if rTopX > lTopX + 0.5 || rBotX > lBotX + 0.5 {
                let centerPoly = DashPath()
                centerPoly.moveTo(lTopX, waveTop)
                centerPoly.lineTo(rTopX, waveTop)
                centerPoly.lineTo(rBotX, glowBotY)
                centerPoly.lineTo(lBotX, glowBotY)
                centerPoly.close()
                canvas.save()
                canvas.clipPath(path: centerPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
        } else if lTopX >= halfW - 1.0 && lBotX >= halfW - 1.0 {
            fwDrawHorizonCarbonGlow(
                canvas: canvas,
                clipRect: clipHorizon,
                midX: glowMidX,
                botLineY: glowBotY,
                glowCol: st.nextHorizonColor,
                pulse: basePulse,
                breath: breath,
                shiftBoost: fade,
                u: u,
                hasWallpaper: true
            )
        } else {
            if rTopX > lTopX + 0.5 || rBotX > lBotX + 0.5 {
                let centerPoly = DashPath()
                centerPoly.moveTo(lTopX, waveTop)
                centerPoly.lineTo(rTopX, waveTop)
                centerPoly.lineTo(rBotX, glowBotY)
                centerPoly.lineTo(lBotX, glowBotY)
                centerPoly.close()
                canvas.save()
                canvas.clipPath(path: centerPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: departCol,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: 0.0,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
            if lTopX > 0.5 || lBotX > 0.5 {
                let leftPoly = DashPath()
                leftPoly.moveTo(0.0, waveTop)
                leftPoly.lineTo(lTopX, waveTop)
                leftPoly.lineTo(lBotX, glowBotY)
                leftPoly.lineTo(0.0, glowBotY)
                leftPoly.close()
                canvas.save()
                canvas.clipPath(path: leftPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
            if rTopX < W - 0.5 || rBotX < W - 0.5 {
                let rightPoly = DashPath()
                rightPoly.moveTo(rTopX, waveTop)
                rightPoly.lineTo(W, waveTop)
                rightPoly.lineTo(W, glowBotY)
                rightPoly.lineTo(rBotX, glowBotY)
                rightPoly.close()
                canvas.save()
                canvas.clipPath(path: rightPoly, evenOdd: false)
                fwDrawHorizonCarbonGlow(
                    canvas: canvas,
                    clipRect: clipHorizon,
                    midX: glowMidX,
                    botLineY: glowBotY,
                    glowCol: st.nextHorizonColor,
                    pulse: basePulse,
                    breath: breath,
                    shiftBoost: fade,
                    u: u,
                    hasWallpaper: true
                )
                canvas.restore()
            }
        }
    }

    if fade <= 0.015 {
        return
    }

    // 3. Twin bottom-anchored tapered slanted light wings sweeping strictly across the lower horizon dome
    let bandW = dClamp(W * 0.12, 54.0 * u, 118.0 * u)
    let waveCol = st.nextAccentColor
    let trailSignRight = isDownshift ? 1.0 : -1.0
    let trailSignLeft = isDownshift ? -1.0 : 1.0

    fwDrawSlantedHorizonWing(
        canvas: canvas,
        topX: rTopX,
        botX: rBotX,
        waveTop: waveTop,
        waveBot: glowBotY,
        trailSign: trailSignRight,
        bandW: bandW,
        coreColor: waveCol,
        fade: fade * navGlowAlpha,
        u: u
    )
    fwDrawSlantedHorizonWing(
        canvas: canvas,
        topX: lTopX,
        botX: lBotX,
        waveTop: waveTop,
        waveBot: glowBotY,
        trailSign: trailSignLeft,
        bandW: bandW,
        coreColor: waveCol,
        fade: fade * navGlowAlpha,
        u: u
    )

    // 4. Expanding elliptical horizon shockwave arc rising smoothly inside the lower dome (never touches keepouts)
    let ringAlpha = dClamp((1.0 - eased * 0.82) * fade * 0.68 * navGlowAlpha, 0.0, 0.70)
    if ringAlpha > 0.02 {
        let ringR = dMax(54.0, glowR * (0.28 + 0.88 * eased))
        let arcSy = dMin(0.70, (clipHorizon.height * 0.88) / dMax(1.0, ringR))
        canvas.save()
        canvas.clipRect(rect: clipHorizon)
        canvas.translate(dx: halfW, dy: glowBotY + 8.0 * u)
        canvas.scale(sx: 1.78, sy: arcSy)
        canvas.drawArc(
            cx: 0.0,
            cy: 0.0,
            radius: ringR,
            startDeg: 180.0,
            endDeg: 360.0,
            color: withAlpha(lightenColor(waveCol, 0.38), ringAlpha),
            lineWidth: dMax(1.6, 2.8 * u * (1.0 - eased * 0.45)),
            cap: DashLineCap.round
        )
        canvas.restore()
    }

    // 5. Luminous ignition streak flashing right along the bottom hairline during the shift pulse
    let streakA = dClamp((0.60 + 0.40 * st.shiftPulse) * fade * navGlowAlpha, 0.0, 0.90)
    let streakHalf = dMax(24.0, isDownshift ? dLerp(W * 0.48, W * 0.08, eased) : dLerp(W * 0.08, W * 0.48, eased))
    if streakA > 0.03 {
        canvas.fillLinearGradient(
            rect: DashRect(x: halfW - streakHalf, y: glowBotY - 2.2 * u, width: streakHalf * 2.0, height: 4.0 * u),
            x1: halfW - streakHalf,
            y1: glowBotY,
            x2: halfW + streakHalf,
            y2: glowBotY,
            colors: [
                withAlpha(waveCol, 0.0),
                withAlpha(lightenColor(waveCol, 0.60), streakA),
                withAlpha(waveCol, 0.0)
            ],
            locations: [0.0, 0.5, 1.0]
        )
    }
}

private func fwDrawHorizonCarbonGlow(
    canvas: DashCanvas,
    clipRect: DashRect,
    midX: Double,
    botLineY: Double,
    glowCol: DashColor,
    pulse: Double,
    breath: Double,
    shiftBoost: Double,
    u: Double,
    hasWallpaper: Bool
) {
    if clipRect.width <= 16.0 || clipRect.height <= 16.0 {
        return
    }
    canvas.save()
    canvas.clipRect(rect: clipRect)

    // Elliptical horizon radial bloom anchored cleanly along the bottom hairline (never clipped by floating keepout)
    let glowR = dMax(118.0 * u, dMin(clipRect.width * 0.38, botLineY * 0.74))
    let domeSy = dMin(0.76, (clipRect.height * 0.96) / dMax(1.0, glowR))
    let strength = hasWallpaper
        ? dClamp((0.42 + 0.14 * shiftBoost) * pulse * breath, 0.08, 0.58)
        : dClamp((0.78 + 0.16 * shiftBoost) * pulse * breath, 0.15, 0.92)
    canvas.save()
    canvas.translate(dx: midX, dy: botLineY + 10.0 * u)
    canvas.scale(sx: 1.78, sy: domeSy)
    canvas.drawRadialGlow(
        cx: 0.0,
        cy: 0.0,
        radius: glowR,
        innerColor: withAlpha(glowCol, strength),
        outerColor: withAlpha(glowCol, 0.0)
    )
    canvas.restore()

    // Subtle 45-deg diagonal carbon-fiber weave texture revealed inside the bottom glow
    let meshW = glowR * 2.75
    let meshH = dMin(glowR * domeSy * 0.96, clipRect.height * 0.95)
    let meshTop = botLineY - meshH
    let meshLeft = midX - meshW * 0.5
    canvas.save()
    canvas.clipRect(rect: DashRect(x: meshLeft, y: meshTop, width: meshW, height: meshH))

    let step = dMax(6.5, 8.5 * u)
    let count = iClamp(roundInt((meshW + meshH * 2.0) / step), 8, 128)
    let meshStrength = hasWallpaper ? (0.028 + 0.038 * shiftBoost) : (0.062 + 0.065 * shiftBoost)
    for i in 0...count {
        let ox = -meshH + toDouble(i) * step
        let x1 = meshLeft + ox
        let distNorm = dAbs((x1 + meshH * 0.45) - midX) / dMax(1.0, meshW * 0.5)
        if distNorm > 0.94 {
            continue
        }
        let lineA = meshStrength * (1.0 - distNorm * distNorm)
        canvas.drawLine(
            x1: x1,
            y1: botLineY,
            x2: x1 + meshH * 0.85,
            y2: meshTop,
            color: rgba(255.0, 255.0, 255.0, lineA),
            width: dMax(1.0, 1.15 * u),
            cap: DashLineCap.butt
        )
    }

    // Soft top vignette fading the carbon-weave texture seamlessly into pure black `#000000` (skip on custom wallpaper)
    if !hasWallpaper {
        let fadeH = meshH * 0.38
        canvas.fillLinearGradient(
            rect: DashRect(x: meshLeft, y: meshTop, width: meshW, height: fadeH),
            x1: midX,
            y1: meshTop,
            x2: midX,
            y2: meshTop + fadeH,
            colors: [rgba(0.0, 0.0, 0.0, 1.0), rgba(0.0, 0.0, 0.0, 0.0)],
            locations: [0.0, 1.0]
        )
    }

    canvas.restore()
    canvas.restore()
}

// ============================================================================
// 2. Signature Dual Curved Scrolling Speed Brackets (`( | 46 | )`)
// ============================================================================

private func fwFormatRideDuration(sec: Double) -> String {
    let totalMin = iMax(0, floorInt(sec / 60.0))
    let hrs = totalMin / 60
    let mins = totalMin % 60
    let minStr = mins < 10 ? "0\(mins)" : "\(mins)"
    return "\(hrs)h \(minStr)m"
}

private func fwDrawScrollingSpeedBrackets(
    canvas: DashCanvas,
    midX: Double,
    midY: Double,
    sc: Double,
    speedVal: Double,
    pointerCol: DashColor,
    alpha: Double,
    showNumbers: Bool
) {
    let a = dClamp(alpha, 0.0, 1.0)
    if a <= 0.02 {
        return
    }

    // Bold, wide inward-curving outer brackets `(` and `)` matching reference automotive HMI proportions
    let vertexOffset = showNumbers ? 208.0 * sc : 148.0 * sc
    let arcR = showNumbers ? 320.0 * sc : 238.0 * sc
    let halfAngle = 22.5
    let arcLw = dMax(2.5, 4.4 * sc)
    let arcCol = rgba(248.0, 250.0, 252.0, 0.96 * a)

    let leftArcCx = midX + (arcR - vertexOffset)
    canvas.drawArc(
        cx: leftArcCx,
        cy: midY,
        radius: arcR,
        startDeg: 180.0 - halfAngle,
        endDeg: 180.0 + halfAngle,
        color: arcCol,
        lineWidth: arcLw,
        cap: DashLineCap.round
    )

    let rightArcCx = midX - (arcR - vertexOffset)
    canvas.drawArc(
        cx: rightArcCx,
        cy: midY,
        radius: arcR,
        startDeg: -halfAngle,
        endDeg: halfAngle,
        color: arcCol,
        lineWidth: arcLw,
        cap: DashLineCap.round
    )

    // Continuous vertical scrolling tick tape (1 km/h minor, 5 km/h mid, 10 km/h bold + numbers)
    let pxPerKmh = 7.4 * sc
    let maxHalfSpan = 98.0 * sc
    let numMaxHalfSpan = 82.0 * sc
    let baseKmh = floorInt(speedVal)
    let minK = baseKmh - 14
    let maxK = baseKmh + 14

    let tickInnerOff = showNumbers ? 132.0 * sc : 102.0 * sc
    let minorOuterOff = showNumbers ? 142.0 * sc : 111.0 * sc
    let majorOuterOff = showNumbers ? 152.0 * sc : 119.0 * sc
    let numOff = 175.0 * sc

    // Pass 1: Tick ladder marks
    for k in minK...maxK {
        let dy = (speedVal - toDouble(k)) * pxPerKmh
        if dAbs(dy) > maxHalfSpan {
            continue
        }
        let ty = midY + dy
        let norm = dAbs(dy) / dMax(1.0, maxHalfSpan)
        let fade = dClamp(1.0 - norm * norm * fwSqrt(norm), 0.24, 1.0)
        let mod10 = ((k % 10) + 10) % 10
        let isMajor = mod10 == 0
        let isFive = mod10 == 5
        let outerOff = isMajor ? majorOuterOff : (isFive ? minorOuterOff + 3.2 * sc : minorOuterOff)
        let lw = dMax(1.4, (isMajor ? 2.6 : (isFive ? 2.0 : 1.5)) * sc)
        let tickA = fade * (isMajor ? 0.96 : (isFive ? 0.85 : 0.68)) * a
        let col = rgba(241.0, 245.0, 249.0, tickA)

        canvas.drawLine(x1: midX - outerOff, y1: ty, x2: midX - tickInnerOff, y2: ty, color: col, width: lw, cap: DashLineCap.butt)
        canvas.drawLine(x1: midX + tickInnerOff, y1: ty, x2: midX + outerOff, y2: ty, color: col, width: lw, cap: DashLineCap.butt)
    }

    // Pass 2: Bold horizontal center pointer bars aligned dead-level with speed center `midY`
    let ptrOuter = vertexOffset - 1.5 * sc
    let ptrInner = tickInnerOff - 5.0 * sc
    let ptrLw = dMax(2.4, 3.8 * sc)
    let pCol = withAlpha(pointerCol, a)
    canvas.drawLine(x1: midX - ptrOuter, y1: midY, x2: midX - ptrInner, y2: midY, color: pCol, width: ptrLw, cap: DashLineCap.butt)
    canvas.drawLine(x1: midX + ptrInner, y1: midY, x2: midX + ptrOuter, y2: midY, color: pCol, width: ptrLw, cap: DashLineCap.butt)

    let tipH = 3.8 * sc
    let tipW = 5.6 * sc
    let leftTip = DashPath()
    leftTip.moveTo(midX - ptrInner + tipW, midY)
    leftTip.lineTo(midX - ptrInner, midY - tipH)
    leftTip.lineTo(midX - ptrInner, midY + tipH)
    leftTip.close()
    canvas.fillPath(path: leftTip, color: pCol)

    let rightTip = DashPath()
    rightTip.moveTo(midX + ptrInner - tipW, midY)
    rightTip.lineTo(midX + ptrInner, midY - tipH)
    rightTip.lineTo(midX + ptrInner, midY + tipH)
    rightTip.close()
    canvas.fillPath(path: rightTip, color: pCol)

    // Pass 3: Crisp major speed tick numbers with soft dark halo so they stay legible when passing the pointer bar
    if showNumbers {
        canvas.save()
        canvas.setShadow(blur: 5.0 * sc, color: rgba(0.0, 0.0, 0.0, 0.96))
        for k in minK...maxK {
            let mod10 = ((k % 10) + 10) % 10
            if mod10 != 0 || k < 0 {
                continue
            }
            let dy = (speedVal - toDouble(k)) * pxPerKmh
            if dAbs(dy) > numMaxHalfSpan {
                continue
            }
            let ty = midY + dy
            let numNorm = dAbs(dy) / dMax(1.0, numMaxHalfSpan)
            let numFade = dClamp(1.0 - numNorm * numNorm * fwSqrt(numNorm), 0.32, 1.0)
            let numCol = rgba(255.0, 255.0, 255.0, numFade * 0.96 * a)
            let numSize = dMax(11.5, 16.0 * sc)
            let kStr = "\(k)"
            canvas.drawText(text: kStr, x: midX - numOff, y: ty, size: numSize, weight: DashFontWeight.bold, color: numCol, align: DashTextAlign.center, monoDigits: true)
            canvas.drawText(text: kStr, x: midX + numOff, y: ty, size: numSize, weight: DashFontWeight.bold, color: numCol, align: DashTextAlign.center, monoDigits: true)
        }
        canvas.clearShadow()
        canvas.restore()
    }
}

// ============================================================================
// 3. Signature Bidirectional Stepless Horizontal Power / G Bar (Zero-Gap Pearl Node)
// ============================================================================

private func fwDrawSteplessPowerBar(
    canvas: DashCanvas,
    x: Double,
    midY: Double,
    w: Double,
    h: Double,
    sc: Double,
    ctx: DashThemeContext,
    alpha: Double,
    rightwardDrive: Bool
) {
    let a = dClamp(alpha, 0.0, 1.0)
    if w <= 16.0 || a <= 0.02 {
        return
    }
    let r = h * 0.5
    fwFillRoundedRect(canvas: canvas, x: x, y: midY - r, w: w, h: h, radius: r, color: rgba(60.0, 70.0, 88.0, 0.92 * a))
    fwStrokeRoundedRect(canvas: canvas, x: x, y: midY - r, w: w, h: h, radius: r, color: rgba(255.0, 255.0, 255.0, 0.14 * a), lineWidth: 1.0)

    // Zero-point anchor: 34% for standard rightward drive (left=regen, right=drive), 66% for mirrored cruise wing
    let zeroX = x + w * (rightwardDrive ? 0.34 : 0.66)
    let dotR = dMax(2.8, 4.0 * sc)
    let activeH = h * 1.12
    let activeR = activeH * 0.5
    let tuck = dMin(dotR * 0.65, activeR * 0.9)
    let outF = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let regF = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)

    // Draw active fill directly rooted inside the zero-point node (ZERO gap between bar and pearl dot!)
    if outF > 0.02 && outF >= regF {
        let isHigh = outF >= 0.72 || ctx.fx.redlineGlow > 0.55
        let fillCol = isHigh ? rgba(255.0, 184.0, 77.0, a) : rgba(255.0, 255.0, 255.0, a)
        if rightwardDrive {
            let startX = dMax(x, zeroX - tuck)
            let maxSpan = dMax(activeH, (x + w) - startX)
            let fillW = dMax(activeH, maxSpan * dClamp(outF, 0.06, 1.0))
            fwFillRoundedRect(canvas: canvas, x: startX, y: midY - activeR, w: fillW, h: activeH, radius: activeR, color: fillCol)
        } else {
            let endX = dMin(x + w, zeroX + tuck)
            let maxSpan = dMax(activeH, endX - x)
            let fillW = dMax(activeH, maxSpan * dClamp(outF, 0.06, 1.0))
            fwFillRoundedRect(canvas: canvas, x: endX - fillW, y: midY - activeR, w: fillW, h: activeH, radius: activeR, color: fillCol)
        }
    } else if regF > 0.02 {
        canvas.save()
        canvas.setShadow(blur: 8.0 * sc, color: rgba(52.0, 238.0, 142.0, 0.65 * a))
        if rightwardDrive {
            let endX = dMin(x + w, zeroX + tuck)
            let maxSpan = dMax(activeH, endX - x)
            let fillW = dMax(activeH, maxSpan * dClamp(regF, 0.08, 1.0))
            fwFillRoundedRect(canvas: canvas, x: endX - fillW, y: midY - activeR, w: fillW, h: activeH, radius: activeR, color: rgba(52.0, 238.0, 142.0, a))
        } else {
            let startX = dMax(x, zeroX - tuck)
            let maxSpan = dMax(activeH, (x + w) - startX)
            let fillW = dMax(activeH, maxSpan * dClamp(regF, 0.08, 1.0))
            fwFillRoundedRect(canvas: canvas, x: startX, y: midY - activeR, w: fillW, h: activeH, radius: activeR, color: rgba(52.0, 238.0, 142.0, a))
        }
        canvas.clearShadow()
        canvas.restore()
    }

    // Crisp pearl zero-point anchor dot seated flush ON TOP of the bar junction
    canvas.fillCircle(cx: zeroX, cy: midY, radius: dotR + 0.9 * sc, color: rgba(8.0, 12.0, 20.0, 0.85 * a))
    canvas.fillCircle(cx: zeroX, cy: midY, radius: dotR, color: rgba(255.0, 255.0, 255.0, 0.98 * a))
}

private func fwDrawGearGlyphText(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    fontSize: Double,
    ctx: DashThemeContext,
    st: MiSportStyle,
    alpha: Double
) {
    let gMix = dClamp(ctx.fx.gearMix, 0.0, 1.0) * dClamp(alpha, 0.0, 1.0)
    if gMix <= 0.02 {
        return
    }
    let label = ctx.effectiveGear.label
    let shiftPulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)
    let sz = fontSize * (1.0 + 0.14 * shiftPulse) * (strLen(label) >= 2 ? 0.92 : 1.0)
    let baseCol = st.isLowSoc
        ? rgba(255.0, 69.0, 58.0, gMix)
        : withAlpha(lightenColor(st.modeColor, 0.20 + 0.24 * shiftPulse), gMix)
    let glowCol: DashColor? = shiftPulse > 0.04
        ? withAlpha(st.modeColor, (0.35 + 0.45 * shiftPulse) * gMix)
        : withAlpha(st.modeColor, 0.26 * gMix)

    fwDrawWideText(
        canvas: canvas,
        text: label,
        x: cx,
        y: cy,
        stretchX: strLen(label) >= 2 ? 1.04 : 1.12,
        size: sz,
        weight: DashFontWeight.heavy,
        color: baseCol,
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: glowCol
    )
}

private func fwDrawBatteryOutlineIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    sc: Double,
    color: DashColor
) {
    canvas.save()
    canvas.translate(dx: cx, dy: cy)
    canvas.scale(sx: sc, sy: sc)
    fwFillRoundedRect(canvas: canvas, x: -5.4, y: -6.4, w: 2.8, h: 1.7, radius: 0.5, color: color)
    fwFillRoundedRect(canvas: canvas, x: 2.6, y: -6.4, w: 2.8, h: 1.7, radius: 0.5, color: color)
    fwStrokeRoundedRect(canvas: canvas, x: -8.0, y: -4.7, w: 16.0, h: 10.2, radius: 1.8, color: color, lineWidth: 1.45)
    canvas.drawLine(x1: -5.0, y1: 0.4, x2: -2.2, y2: 0.4, color: color, width: 1.25, cap: DashLineCap.round)
    canvas.drawLine(x1: 2.2, y1: 0.4, x2: 5.0, y2: 0.4, color: color, width: 1.25, cap: DashLineCap.round)
    canvas.drawLine(x1: 3.6, y1: -1.0, x2: 3.6, y2: 1.8, color: color, width: 1.25, cap: DashLineCap.round)
    canvas.restore()
}

private func fwDrawPowerReadoutText(
    canvas: DashCanvas,
    rightX: Double,
    y: Double,
    numSize: Double,
    unitSize: Double,
    ctx: DashThemeContext,
    st: MiSportStyle,
    alpha: Double
) {
    let a = dClamp(alpha, 0.0, 1.0)
    let pm = dClamp(ctx.fx.powerMix, 0.0, 1.0) * a
    let gm = dClamp(1.0 - ctx.fx.powerMix, 0.0, 1.0) * a
    let isHighOut = ctx.fx.loadOutFrac >= 0.72 || ctx.fx.redlineGlow > 0.55

    if pm > 0.02 {
        let watts = ctx.s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let wInt = roundInt(watts)
        let numStr = "\(wInt)"
        let valCol = st.isRegen
            ? rgba(52.0, 238.0, 142.0, pm)
            : (isHighOut ? rgba(255.0, 224.0, 153.0, pm) : rgba(255.0, 255.0, 255.0, pm))
        let unitCol = st.isRegen
            ? rgba(52.0, 238.0, 142.0, 0.90 * pm)
            : rgba(226.0, 236.0, 248.0, 0.90 * pm)
        let unitW = unitSize * 1.15
        canvas.drawText(text: "W", x: rightX, y: y + numSize * 0.12, size: unitSize, weight: DashFontWeight.bold, color: unitCol, align: DashTextAlign.right)
        fwDrawWideText(
            canvas: canvas,
            text: numStr,
            x: rightX - unitW,
            y: y,
            stretchX: 1.08,
            size: numSize,
            weight: DashFontWeight.heavy,
            color: valCol,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    if gm > 0.02 {
        let gStr = fmtSigned2(ctx.s.longitudinalG)
        let valCol = ctx.s.longitudinalG < -0.04
            ? rgba(52.0, 238.0, 142.0, gm)
            : rgba(255.0, 255.0, 255.0, gm)
        let unitCol = rgba(214.0, 226.0, 240.0, 0.90 * gm)
        let unitW = unitSize * 1.05
        canvas.drawText(text: "G", x: rightX, y: y + numSize * 0.12, size: unitSize, weight: DashFontWeight.bold, color: unitCol, align: DashTextAlign.right)
        fwDrawWideText(
            canvas: canvas,
            text: gStr,
            x: rightX - unitW,
            y: y,
            stretchX: 1.06,
            size: numSize * 0.92,
            weight: DashFontWeight.heavy,
            color: valCol,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

private func fwPowerTitleText(ctx: DashThemeContext, st: MiSportStyle) -> String {
    if ctx.fx.powerMix >= 0.5 {
        if st.isRegen {
            return "动能回收"
        }
        if ctx.fx.loadOutFrac >= 0.72 || ctx.fx.redlineGlow > 0.55 {
            return "高能输出"
        }
        return "瞬时功率"
    }
    return ctx.s.longitudinalG < -0.04 ? "制动力度" : "纵向加速"
}

private func fwPowerTitleColor(ctx: DashThemeContext, st: MiSportStyle, alpha: Double) -> DashColor {
    if st.isRegen || (ctx.fx.powerMix < 0.5 && ctx.s.longitudinalG < -0.04) {
        return rgba(52.0, 238.0, 142.0, alpha)
    }
    if ctx.fx.powerMix >= 0.5 && (ctx.fx.loadOutFrac >= 0.72 || ctx.fx.redlineGlow > 0.55) {
        return rgba(255.0, 184.0, 77.0, alpha)
    }
    return rgba(236.0, 242.0, 250.0, 0.92 * alpha)
}

private func fwCompactPowerLabel(ctx: DashThemeContext, st: MiSportStyle) -> String {
    if ctx.fx.powerMix >= 0.5 {
        if st.isRegen {
            return "回收"
        }
        if ctx.fx.loadOutFrac >= 0.72 || ctx.fx.redlineGlow > 0.55 {
            return "高能"
        }
        return "功率"
    }
    return ctx.s.longitudinalG < -0.04 ? "制动" : "加速"
}

// ============================================================================
// 4. Unified Lower-Right Essential Telemetry Panel (Navigation Mode)
//    Strictly essential driving data only: Big Speed, Power + Bar, Battery, TPMS
// ============================================================================

private func fwDrawCompactNavTelemetryPanel(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    alpha: Double
) {
    let a = dClamp(alpha, 0.0, 1.0)
    if a <= 0.02 || rect.width < 64.0 || rect.height < 72.0 {
        return
    }
    let m = ctx.metrics
    let hiScale = dMax(1.0, m.geomScale)
    let padX = dClamp(rect.width * 0.035, 3.0, 12.0 * hiScale)
    let innerX = rect.x + padX
    let innerW = dMax(56.0, rect.width - padX * 2.0)
    let innerRight = innerX + innerW
    let innerMidX = innerX + innerW * 0.5
    let h = rect.height
    let barSc = dClamp(dMin(innerW / 180.0, h / 210.0), 0.55, 2.2)

    // 1. Giant Speed + km/h + Pure-Character Gear Centered Underneath
    let hasGear = ctx.fx.gearMix > 0.02
    let speedStr = dashboardSpeedText(ctx.s)
    let is3 = strLen(speedStr) >= 3
    let speedPt = dClamp(dMin(h * (hasGear ? 0.268 : 0.285), innerW * (is3 ? 0.30 : 0.42)), 23.0, 120.0 * hiScale)
    let speedY = rect.y + h * (hasGear ? 0.145 : 0.195)

    canvas.save()
    canvas.setShadow(blur: 10.0 * m.geomScale, color: rgba(0.0, 0.0, 0.0, 0.88))
    fwDrawWideText(
        canvas: canvas,
        text: speedStr,
        x: innerMidX,
        y: speedY,
        stretchX: is3 ? 1.03 : 1.08,
        size: speedPt,
        weight: DashFontWeight.heavy,
        color: rgba(255.0, 255.0, 255.0, a),
        align: DashTextAlign.center,
        monoDigits: true
    )
    canvas.clearShadow()
    canvas.restore()

    let unitPt = dClamp(h * 0.062, 9.0, 20.0 * hiScale)
    canvas.drawText(
        text: "km/h",
        x: innerMidX,
        y: rect.y + h * (hasGear ? 0.295 : 0.362),
        size: unitPt,
        weight: DashFontWeight.semibold,
        color: rgba(218.0, 230.0, 244.0, 0.86 * a),
        align: DashTextAlign.center
    )

    if hasGear {
        let gearPt = dClamp(h * 0.092, 11.5, 28.0 * hiScale)
        fwDrawGearGlyphText(
            canvas: canvas,
            cx: innerMidX,
            cy: rect.y + h * 0.396,
            fontSize: gearPt,
            ctx: ctx,
            st: st,
            alpha: a
        )
    }

    // 2. Real-Time Power (Integer Watts or ±G) + Signature 66%-Zero-Point Bidirectional Bar
    let pwrRowY = rect.y + h * 0.502
    let pwrBarY = rect.y + h * 0.590
    let pwrLblPt = dClamp(h * 0.064, 9.5, 19.0 * hiScale)
    let pwrNumPt = dClamp(dMin(h * 0.110, innerW * 0.148), 13.5, 38.0 * hiScale)
    let pwrUnitPt = dClamp(pwrNumPt * 0.56, 9.5, 21.0 * hiScale)

    canvas.drawText(
        text: fwCompactPowerLabel(ctx: ctx, st: st),
        x: innerX,
        y: pwrRowY + pwrNumPt * 0.08,
        size: pwrLblPt,
        weight: DashFontWeight.bold,
        color: fwPowerTitleColor(ctx: ctx, st: st, alpha: 0.90 * a),
        align: DashTextAlign.left
    )
    fwDrawPowerReadoutText(
        canvas: canvas,
        rightX: innerRight,
        y: pwrRowY,
        numSize: pwrNumPt,
        unitSize: pwrUnitPt,
        ctx: ctx,
        st: st,
        alpha: a
    )
    fwDrawSteplessPowerBar(
        canvas: canvas,
        x: innerX,
        midY: pwrBarY,
        w: innerW,
        h: dClamp(h * 0.025, 3.8, 8.5 * hiScale),
        sc: barSc,
        ctx: ctx,
        alpha: a,
        rightwardDrive: true
    )

    // 3. Vehicle Battery (SOC % + Range/Voltage + Emerald SOC Bar; GPS-only degrades cleanly to Trip + Clock)
    let batRowY = rect.y + h * 0.682
    let batBarY = rect.y + h * 0.742
    let batBarH = dClamp(h * 0.019, 3.0, 6.2 * hiScale)

    if ctx.signals.hasVehicleBattery {
        let socPt = dClamp(h * 0.084, 11.5, 28.0 * hiScale)
        let subPt = dClamp(h * 0.068, 10.0, 22.0 * hiScale)
        let socCol = st.isLowSoc
            ? rgba(255.0, 69.0, 58.0, st.lowPulse * a)
            : rgba(60.0, 230.0, 105.0, a)
        canvas.drawText(
            text: ctx.battery.percentText,
            x: innerX,
            y: batRowY,
            size: socPt,
            weight: DashFontWeight.heavy,
            color: socCol,
            align: DashTextAlign.left,
            monoDigits: true
        )
        let rightBatStr: String
        if let rng = ctx.s.vehicleRangeKm {
            rightBatStr = "\(roundInt(dMax(0.0, rng)))km"
        } else {
            if let vt = ctx.battery.voltageText {
                rightBatStr = vt
            } else {
                rightBatStr = ""
            }
        }
        if !rightBatStr.isEmpty {
            canvas.drawText(
                text: rightBatStr,
                x: innerRight,
                y: batRowY + 1.0,
                size: subPt,
                weight: DashFontWeight.bold,
                color: rgba(216.0, 228.0, 242.0, 0.90 * a),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }
        fwFillRoundedRect(canvas: canvas, x: innerX, y: batBarY - batBarH * 0.5, w: innerW, h: batBarH, radius: batBarH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.20 * a))
        let fillRatio = dClamp(ctx.fx.batFrac, 0.02, 1.0)
        fwFillRoundedRect(canvas: canvas, x: innerX, y: batBarY - batBarH * 0.5, w: dMax(batBarH, innerW * fillRatio), h: batBarH, radius: batBarH * 0.5, color: socCol)
    } else {
        let tripPt = dClamp(h * 0.078, 11.0, 22.0)
        let clkPt = dClamp(h * 0.066, 10.0, 18.0)
        canvas.drawText(
            text: "\(fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))) km",
            x: innerX,
            y: batRowY,
            size: tripPt,
            weight: DashFontWeight.bold,
            color: rgba(255.0, 255.0, 255.0, a),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: snapshotClockText(ctx.s),
            x: innerRight,
            y: batRowY,
            size: clkPt,
            weight: DashFontWeight.bold,
            color: rgba(180.0, 198.0, 218.0, 0.88 * a),
            align: DashTextAlign.right,
            monoDigits: true
        )
        fwFillRoundedRect(canvas: canvas, x: innerX, y: batBarY - batBarH * 0.5, w: innerW, h: batBarH, radius: batBarH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.16 * a))
        let spdRatio = dClamp(ctx.fx.speedFrac, 0.04, 1.0)
        fwFillRoundedRect(canvas: canvas, x: innerX, y: batBarY - batBarH * 0.5, w: dMax(batBarH, innerW * spdRatio), h: batBarH, radius: batBarH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.90 * a))
    }

    // 4. High-Priority Frameless TPMS (strictly omits `bar`; auto-stacks 2 unclipped rows on compact 5" panels, centered single row on wide ZEEHO/7")
    let tpTop = rect.y + h * 0.774
    let tpH = dMax(20.0, (rect.y + h) - tpTop)
    if hasPriorityTirePressure(ctx) {
        let preferTwoRows = innerW < 214.0 * m.geomScale && tpH >= mSp(m, 16.0) * 1.90
        if preferTwoRows {
            let tpW = dMin(innerW, 172.0 * m.geomScale)
            let tpX = innerMidX - tpW * 0.5
            let tpRect = DashRect(x: tpX, y: tpTop, width: tpW, height: tpH)
            drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
        } else {
            let estWheelVis = mPx(m, 6.0) + mWx(m, 5.5) + mSp(m, 13.5) * 0.96 + mSp(m, 17.5) * 2.02 + mSp(m, 13.5) * 2.52
            let tpGap = mWx(m, 10.0)
            let tpW = dMin(innerW, dMax(estWheelVis * 2.0 + mWx(m, 26.0), mWx(m, 224.0)))
            let actualHalfW = (tpW - tpGap) * 0.5
            let visSpan = dMin(tpW, actualHalfW + tpGap + estWheelVis)
            let tpX = dClamp(innerMidX - visSpan * 0.5, innerX, innerRight - tpW)
            let tpRect = DashRect(x: tpX, y: tpTop, width: tpW, height: tpH)
            drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
        }
    } else {
        let src = sourceIndicator(s: ctx.s, darkStyle: true)
        let rowY = tpTop + tpH * 0.54
        let dotR = dMax(2.8, 3.4 * m.geomScale)
        canvas.fillCircle(cx: innerX + dotR, cy: rowY, radius: dotR, color: withAlpha(src.color, a))
        canvas.drawText(
            text: src.label,
            x: innerX + dotR * 2.0 + 6.0 * m.geomScale,
            y: rowY,
            size: dClamp(h * 0.064, 9.5, 16.0),
            weight: DashFontWeight.bold,
            color: rgba(190.0, 206.0, 224.0, 0.88 * a),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: fwFormatRideDuration(sec: ctx.s.displayedTripDurationSec),
            x: innerRight,
            y: rowY,
            size: dClamp(h * 0.064, 9.5, 16.0),
            weight: DashFontWeight.bold,
            color: rgba(216.0, 228.0, 242.0, 0.90 * a),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

// ============================================================================
// 5. Frameless Symmetrical Bottom Telemetry Bar (Cruise Mode: Clock/Source | Dead-Center TPMS | Ride Duration)
// ============================================================================

private func fwDrawBottomHairlineBar(
    canvas: DashCanvas,
    x: Double,
    lineY: Double,
    w: Double,
    h: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    showClockLeft: Bool
) {
    let m = ctx.metrics
    let midY = lineY + h * 0.52
    let barMidX = x + w * 0.5

    // Full-width subtle hairline divider
    canvas.drawLine(
        x1: x,
        y1: lineY,
        x2: x + w,
        y2: lineY,
        color: rgba(255.0, 255.0, 255.0, 0.20),
        width: dMax(1.2, mLine(m, 1.2)),
        cap: DashLineCap.butt
    )

    // Left: Clock (+ Weather Temp) + Status Dot on keepout screens, or Source Dot + Label on clean screens
    let srcInfo = sourceIndicator(s: ctx.s, darkStyle: true)
    let edgeTextSize = dClamp(mSp(m, 16.5), 12.0, 22.0)
    var leftEndX = x
    if showClockLeft {
        let clk = snapshotClockText(ctx.s)
        canvas.drawText(
            text: clk,
            x: x,
            y: midY,
            size: edgeTextSize,
            weight: DashFontWeight.heavy,
            color: pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )
        leftEndX = x + edgeTextSize * 3.25
        if let wt = ctx.s.weather.temperatureC {
            let wtStr = "\(roundInt(wt))°"
            let wtSize = dClamp(mSp(m, 14.5), 11.0, 19.0)
            canvas.drawText(
                text: wtStr,
                x: leftEndX + 8.0 * m.geomScale,
                y: midY + 0.5,
                size: wtSize,
                weight: DashFontWeight.bold,
                color: pal.textSecondary,
                align: DashTextAlign.left,
                monoDigits: true
            )
            leftEndX = leftEndX + 8.0 * m.geomScale + wtSize * 2.1
        }
        let dotR = dMax(3.0, 3.6 * m.geomScale)
        canvas.fillCircle(cx: leftEndX + 10.0 * m.geomScale, cy: midY, radius: dotR, color: srcInfo.color)
        leftEndX = leftEndX + 18.0 * m.geomScale
    } else {
        let dotR = dMax(3.2, 3.8 * m.geomScale)
        canvas.fillCircle(cx: x + dotR, cy: midY, radius: dotR, color: srcInfo.color)
        let srcSz = dClamp(mSp(m, 15.0), 11.5, 19.5)
        canvas.drawText(
            text: srcInfo.label,
            x: x + dotR * 2.0 + 7.0 * m.geomScale,
            y: midY,
            size: srcSz,
            weight: DashFontWeight.bold,
            color: pal.textSecondary,
            align: DashTextAlign.left,
            monoDigits: true
        )
        leftEndX = x + dotR * 2.0 + 7.0 * m.geomScale + srcSz * 4.5
    }

    // Right: Mirrored frameless Ride Duration (`0h 18m` — or pulsing Low-SOC warning; replaces redundant gear tag)
    let rightText = st.isLowSoc ? "低电预警" : fwFormatRideDuration(sec: ctx.s.displayedTripDurationSec)
    let rightCol = st.isLowSoc
        ? rgba(255.0, 69.0, 58.0, st.lowPulse)
        : (showClockLeft ? pal.textPrimary : pal.textSecondary)
    let rightSize = showClockLeft ? edgeTextSize : dClamp(mSp(m, 15.5), 11.5, 20.5)
    canvas.drawText(
        text: rightText,
        x: x + w,
        y: midY,
        size: rightSize,
        weight: DashFontWeight.heavy,
        color: rightCol,
        align: DashTextAlign.right,
        monoDigits: true
    )
    let rightStartX = x + w - rightSize * (st.isLowSoc ? 4.2 : 3.9)

    // Dead-Center (`barMidX == W * 0.5`): Symmetrically Centered Frameless TPMS (or Compass Heading)
    let leftBound = leftEndX + 8.0 * m.geomScale
    let rightBound = rightStartX - 8.0 * m.geomScale
    let symHalfSpan = dMin(barMidX - leftBound, rightBound - barMidX)
    let totalAvailW = rightBound - leftBound
    if hasPriorityTirePressure(ctx) && totalAvailW > 110.0 {
        let estWheelVis = mPx(m, 6.0) + mWx(m, 5.5) + mSp(m, 13.5) * 0.96 + mSp(m, 17.5) * 2.02 + mSp(m, 13.5) * 2.52
        let tpGap = mWx(m, 10.0)
        let idealHalfW = dMax(estWheelVis + mWx(m, 15.0), mWx(m, 114.0))
        let maxCenteredW = dMax(110.0, dMin(totalAvailW, symHalfSpan * 2.0 + mWx(m, 24.0)))
        let tpW = dMin(maxCenteredW, idealHalfW * 2.0 + tpGap)
        let actualHalfW = (tpW - tpGap) * 0.5
        let visualSpan = dMin(tpW, actualHalfW + tpGap + estWheelVis)
        let tpX = dClamp(barMidX - visualSpan * 0.5, leftBound, rightBound - tpW)
        let tpH = dMin(h * 0.78, mHy(m, 30.0))
        let tpRect = DashRect(x: tpX, y: midY - tpH * 0.5, width: tpW, height: tpH)
        drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
    } else if totalAvailW > 90.0 {
        let deg = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
        let headingStr = "\(ctx.s.compassLabel) \(fmtDeg3(toDouble(deg)))°"
        let hSize = dClamp(mSp(m, 14.5), 11.0, 18.5)
        canvas.drawText(
            text: headingStr,
            x: barMidX,
            y: midY,
            size: hSize,
            weight: DashFontWeight.bold,
            color: pal.textMuted,
            align: DashTextAlign.center,
            monoDigits: true
        )
    }
}

// ============================================================================
// 5. Mode A: Clean / Full-Screen Symmetric 3-Column Cockpit (ZEEHO / Phone / Clean)
// ============================================================================

private func fwDrawCleanTopStatusBar(
    canvas: DashCanvas,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle
) {
    let sc = dMin(ctx.metrics.geomScale, dMin(w / 780.0, h / 46.0))
    let midY = y + h * 0.42
    let bat = ctx.battery

    // Left: Real Vehicle Battery + Range + Emerald SOC bar (never fakes or leaks phone battery!)
    if ctx.signals.hasVehicleBattery {
        let batCol = st.isLowSoc ? rgba(255.0, 69.0, 58.0) : rgba(248.0, 250.0, 252.0)
        fwDrawBatteryOutlineIcon(canvas: canvas, cx: x + 10.0 * sc, cy: midY, sc: sc * 1.15, color: batCol)
        let txtX = x + 26.0 * sc
        let primarySize = dMax(14.5, 21.0 * sc)
        let leftMain: String
        if let rng = ctx.s.vehicleRangeKm {
            leftMain = "\(bat.percentText)  \(roundInt(dMax(0.0, rng)))km"
        } else {
            if let vt = bat.voltageText {
                leftMain = "\(bat.percentText)  \(vt)"
            } else {
                leftMain = bat.percentText
            }
        }
        canvas.drawText(
            text: leftMain,
            x: txtX,
            y: midY,
            size: primarySize,
            weight: DashFontWeight.bold,
            color: st.isLowSoc ? rgba(255.0, 82.0, 74.0) : pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )

        // Rounded emerald SOC progress bar beneath battery readout
        let barW = dClamp(toDouble(strLen(leftMain)) * primarySize * 0.56 + 24.0 * sc, 94.0 * sc, w * 0.30)
        let barH = dMax(4.0, 5.5 * sc)
        let barY = midY + 14.5 * sc
        fwFillRoundedRect(canvas: canvas, x: x, y: barY, w: barW, h: barH, radius: barH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.22))
        let fillRatio = dClamp(ctx.fx.batFrac, 0.0, 1.0)
        if fillRatio > 0.01 {
            let fillCol = st.isLowSoc
                ? rgba(255.0, 69.0, 58.0, st.lowPulse)
                : rgba(60.0, 230.0, 105.0, 1.0)
            fwFillRoundedRect(canvas: canvas, x: x, y: barY, w: dMax(barH, barW * fillRatio), h: barH, radius: barH * 0.5, color: fillCol)
        }
    } else {
        let src = sourceIndicator(s: ctx.s, darkStyle: true)
        canvas.fillCircle(cx: x + 6.0 * sc, cy: midY, radius: dMax(3.5, 4.2 * sc), color: src.color)
        canvas.drawText(
            text: src.label,
            x: x + 16.0 * sc,
            y: midY,
            size: dMax(13.5, 17.5 * sc),
            weight: DashFontWeight.bold,
            color: pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )
    }

    // Center: Real Vehicle Status (`READY` / `GPS` / `DEMO` / `低电`)
    let centerTag: String
    let centerCol: DashColor
    if st.isLowSoc {
        centerTag = "LOW BATTERY"
        centerCol = rgba(255.0, 69.0, 58.0, st.lowPulse)
    } else if ctx.signals.hasBLEMode {
        centerTag = "READY"
        centerCol = rgba(60.0, 230.0, 105.0)
    } else if ctx.s.isSimulated {
        centerTag = "DEMO"
        centerCol = rgba(168.0, 132.0, 255.0)
    } else {
        centerTag = "GPS"
        centerCol = rgba(72.0, 168.0, 255.0)
    }
    canvas.drawText(
        text: centerTag,
        x: x + w * 0.5,
        y: midY + 1.0 * sc,
        size: dMax(14.5, 20.0 * sc),
        weight: DashFontWeight.heavy,
        color: centerCol,
        align: DashTextAlign.center,
        kern: 1.4 * sc
    )

    // Right: Real Weather Temp (when available) + Real Clock (`HH:mm`)
    let clockStr = snapshotClockText(ctx.s)
    let clockSize = dMax(15.0, 21.5 * sc)
    canvas.drawText(
        text: clockStr,
        x: x + w,
        y: midY + 1.0 * sc,
        size: clockSize,
        weight: DashFontWeight.bold,
        color: pal.textPrimary,
        align: DashTextAlign.right,
        monoDigits: true
    )
    if let tempC = ctx.s.weather.temperatureC {
        let tStr = "\(roundInt(tempC))°"
        let tSize = dMax(14.0, 19.5 * sc)
        canvas.drawText(
            text: tStr,
            x: x + w - clockSize * 3.45,
            y: midY + 1.0 * sc,
            size: tSize,
            weight: DashFontWeight.bold,
            color: pal.textSecondary,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

private func fwDrawFullScreenCockpit(
    canvas: DashCanvas,
    stageX: Double,
    stageTop: Double,
    stageW: Double,
    stageH: Double,
    workY0: Double,
    workY1: Double,
    topBarY: Double,
    topBarH: Double,
    botLineY: Double,
    botBarH: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle
) {
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))
    let nonNavAlpha = dClamp(1.0 - navEase * 1.65, 0.0, 1.0)
    let sc = dMin(stageH / 380.0, stageW / 930.0)
    let midX = stageX + stageW * 0.5
    let midY = stageTop + stageH * 0.48

    // 1. Cruise 3-Column Symmetric Stage (with Top Status Bar & Bottom Hairline Bar)
    if nonNavAlpha > 0.02 {
        fwDrawCleanTopStatusBar(
            canvas: canvas,
            x: stageX,
            y: topBarY,
            w: stageW,
            h: topBarH,
            ctx: ctx,
            pal: pal,
            st: st
        )

        let showNums = stageW >= 620.0 * sc
        let bracketHalfH = (showNums ? 122.5 : 91.1) * sc
        let hasGear = ctx.fx.gearMix > 0.02
        let speedStr = dashboardSpeedText(ctx.s)
        let isThreeDigit = strLen(speedStr) >= 3
        let speedSize = dMax(70.0, (isThreeDigit ? 104.0 : 128.0) * sc)
        canvas.save()
        canvas.setShadow(blur: 14.0 * sc, color: rgba(0.0, 0.0, 0.0, 0.90))
        fwDrawWideText(
            canvas: canvas,
            text: speedStr,
            x: midX,
            y: midY,
            stretchX: isThreeDigit ? 1.04 : 1.11,
            size: speedSize,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.center,
            monoDigits: true
        )
        canvas.clearShadow()
        canvas.restore()

        canvas.drawText(
            text: "km/h",
            x: midX,
            y: midY + speedSize * 0.47,
            size: dMax(13.0, 18.0 * sc),
            weight: DashFontWeight.semibold,
            color: rgba(232.0, 240.0, 250.0, 0.88 * nonNavAlpha),
            align: DashTextAlign.center
        )

        if hasGear {
            let gearPt = dMax(18.0, 28.0 * sc)
            let gearCy = midY + bracketHalfH - gearPt * 0.12
            fwDrawGearGlyphText(
                canvas: canvas,
                cx: midX,
                cy: gearCy,
                fontSize: gearPt,
                ctx: ctx,
                st: st,
                alpha: nonNavAlpha
            )
        }

        // Bold & wide dual curved scrolling speed brackets
        fwDrawScrollingSpeedBrackets(
            canvas: canvas,
            midX: midX,
            midY: midY,
            sc: sc,
            speedVal: dMax(0.0, ctx.s.speedKmh),
            pointerCol: st.pointerColor,
            alpha: nonNavAlpha,
            showNumbers: showNums
        )

        // Left Frameless Wing: Trip Distance + Progress Bar + Max/Avg Speed + Real Voltage
        let leftAvailRight = midX - (showNums ? 228.0 : 164.0) * sc
        let leftMinX = stageX + 6.0 * sc
        let wingW = dClamp(leftAvailRight - leftMinX, 114.0 * sc, 224.0 * sc)
        let leftX = dMax(leftMinX, leftAvailRight - wingW)
        let barH = dMax(4.5, 7.2 * sc)

        let distStr = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
        let numSize = dMax(20.0, 40.0 * sc)
        let unitSize = dMax(12.5, 19.5 * sc)
        let topY = midY - 36.0 * sc
        let distCharW = toDouble(strLen(distStr)) * numSize * 0.63
        fwDrawWideText(
            canvas: canvas,
            text: distStr,
            x: leftX,
            y: topY,
            stretchX: 1.08,
            size: numSize,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: "km",
            x: leftX + distCharW + 7.0 * sc,
            y: topY + numSize * 0.14,
            size: unitSize,
            weight: DashFontWeight.semibold,
            color: rgba(224.0, 234.0, 246.0, 0.90 * nonNavAlpha),
            align: DashTextAlign.left
        )

        // Mirrored left horizontal rounded progress bar
        fwFillRoundedRect(canvas: canvas, x: leftX, y: midY - barH * 0.5, w: wingW, h: barH, radius: barH * 0.5, color: rgba(60.0, 70.0, 88.0, 0.92 * nonNavAlpha))
        fwStrokeRoundedRect(canvas: canvas, x: leftX, y: midY - barH * 0.5, w: wingW, h: barH, radius: barH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.12 * nonNavAlpha), lineWidth: 1.0)
        let leftRatio = ctx.signals.hasVehicleBattery
            ? dClamp(ctx.fx.batFrac, 0.04, 1.0)
            : dClamp(ctx.fx.speedFrac, 0.04, 1.0)
        let leftFillCol = st.isLowSoc
            ? rgba(255.0, 69.0, 58.0, st.lowPulse * nonNavAlpha)
            : rgba(255.0, 255.0, 255.0, nonNavAlpha)
        fwFillRoundedRect(canvas: canvas, x: leftX, y: midY - barH * 0.5, w: dMax(barH, wingW * leftRatio), h: barH, radius: barH * 0.5, color: leftFillCol)

        // Lower Row 1: Max Speed / Avg Speed (real ride stats)
        let botY = midY + 34.0 * sc
        let subValSize = dMax(15.5, 24.5 * sc)
        let maxStr = fmt1(dMax(0.0, ctx.s.maxSpeedKmh))
        let avgStr = fmt1(dMax(0.0, ctx.s.avgSpeedKmh))
        canvas.drawText(
            text: "极速 \(maxStr)",
            x: leftX,
            y: botY,
            size: subValSize,
            weight: DashFontWeight.bold,
            color: rgba(255.0, 255.0, 255.0, 0.96 * nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )

        // Lower Row 2: Real Battery Voltage (when available) + Avg Speed
        let infoY = botY + 34.0 * sc
        let infoSize = dMax(13.5, 19.5 * sc)
        if let vt = ctx.battery.voltageText {
            canvas.drawText(
                text: "\(vt)  ·  均速 \(avgStr)",
                x: leftX,
                y: infoY,
                size: infoSize,
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 108.0, 102.0, nonNavAlpha)
                    : rgba(206.0, 224.0, 244.0, 0.92 * nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "均速 \(avgStr) km/h",
                x: leftX,
                y: infoY,
                size: infoSize,
                weight: DashFontWeight.semibold,
                color: rgba(196.0, 214.0, 234.0, 0.88 * nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        }

        // Right Frameless Wing: Perfectly Symmetrical Bidirectional Zero-Point Power/G Bar + Peak Power
        let barX = midX + (showNums ? 228.0 : 164.0) * sc
        let barMaxRight = stageX + stageW - 6.0 * sc
        let barW = dMin(wingW, dMax(104.0 * sc, barMaxRight - barX))
        let barRight = barX + barW

        canvas.drawText(
            text: fwPowerTitleText(ctx: ctx, st: st),
            x: barRight,
            y: topY,
            size: dMax(14.0, 21.0 * sc),
            weight: DashFontWeight.bold,
            color: fwPowerTitleColor(ctx: ctx, st: st, alpha: nonNavAlpha),
            align: DashTextAlign.right
        )

        fwDrawSteplessPowerBar(
            canvas: canvas,
            x: barX,
            midY: midY,
            w: barW,
            h: barH,
            sc: sc,
            ctx: ctx,
            alpha: nonNavAlpha,
            rightwardDrive: false
        )

        fwDrawPowerReadoutText(
            canvas: canvas,
            rightX: barRight,
            y: botY,
            numSize: numSize,
            unitSize: unitSize,
            ctx: ctx,
            st: st,
            alpha: nonNavAlpha
        )

        if ctx.fx.powerMix >= 0.5 {
            let pk = dMax(ctx.s.peakPowerWatts, dMax(0.0, ctx.s.vehiclePowerWatts ?? 0.0))
            if pk >= 80.0 {
                canvas.drawText(
                    text: "峰值 \(roundInt(pk)) W",
                    x: barRight,
                    y: infoY,
                    size: infoSize,
                    weight: DashFontWeight.semibold,
                    color: rgba(206.0, 222.0, 240.0, 0.88 * nonNavAlpha),
                    align: DashTextAlign.right,
                    monoDigits: true
                )
            }
        }

        fwDrawBottomHairlineBar(
            canvas: canvas,
            x: stageX,
            lineY: botLineY,
            w: stageW,
            h: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            showClockLeft: false
        )
    }

    // 2. Seamless Navigation Split Stage: LEFT Full-Height Map + LOWER-RIGHT Essential Vehicle Telemetry
    if navEase > 0.02 {
        let navGap = dMax(10.0, 14.0 * ctx.metrics.geomScale)
        let navW = stageW * 0.655
        let navY = workY0 + 6.0 * ctx.metrics.heightScale
        let navH = dMax(120.0, (workY1 - 6.0 * ctx.metrics.heightScale) - navY)
        let navSlot = SlotPlacement(
            rect: DashRect(x: stageX, y: navY, width: navW, height: navH),
            alpha: navEase,
            scale: 0.96 + 0.04 * navEase
        )
        drawNavViewportWidget(
            canvas: canvas,
            slot: navSlot,
            slideOffsetX: -16.0 * sc * (1.0 - navEase),
            ctx: ctx,
            pal: pal,
            frameStyle: NavFrameStyle.seamlessVignette
        )

        // Subtle vertical divider separating full-height left map and right telemetry column
        let sepX = stageX + navW + navGap * 0.5
        canvas.drawLine(
            x1: sepX,
            y1: navY + 12.0 * ctx.metrics.heightScale,
            x2: sepX,
            y2: navY + navH - 12.0 * ctx.metrics.heightScale,
            color: rgba(255.0, 255.0, 255.0, 0.14 * navEase),
            width: 1.2,
            cap: DashLineCap.round
        )

        let rightX = stageX + navW + navGap
        let rightW = dMax(110.0, (stageX + stageW) - rightX)

        // Top-right minimal clock + status header, anchoring core telemetry cleanly in the lower-right panel
        let hiSc = dMax(1.0, ctx.metrics.geomScale)
        let headerH = dClamp(navH * 0.13, 30.0, 56.0 * hiSc)
        let hdrY = navY + headerH * 0.45
        let clkPt = dClamp(headerH * 0.44, 14.0, 24.0 * hiSc)
        let statusTag = ctx.signals.hasBLEMode ? "READY" : (ctx.s.isSimulated ? "DEMO" : "GPS")
        let statusCol = ctx.signals.hasBLEMode
            ? rgba(60.0, 230.0, 105.0, navEase)
            : rgba(72.0, 168.0, 255.0, navEase)
        canvas.drawText(
            text: statusTag,
            x: rightX + 6.0 * hiSc,
            y: hdrY,
            size: dClamp(clkPt * 0.82, 12.0, 20.0 * hiSc),
            weight: DashFontWeight.heavy,
            color: statusCol,
            align: DashTextAlign.left,
            kern: 1.0
        )
        canvas.drawText(
            text: snapshotClockText(ctx.s),
            x: rightX + rightW - 4.0,
            y: hdrY,
            size: clkPt,
            weight: DashFontWeight.bold,
            color: rgba(240.0, 246.0, 255.0, 0.94 * navEase),
            align: DashTextAlign.right,
            monoDigits: true
        )

        // Anchor essential vehicle data (Big Speed, Power, Battery, TPMS) in the lower-right area
        let panelH = dMin(navH - headerH - 6.0, dMax(navH * 0.72, 235.0 * ctx.metrics.heightScale))
        let panelY = navY + navH - panelH
        let infoRect = DashRect(x: rightX, y: panelY, width: rightW, height: panelH)
        fwDrawCompactNavTelemetryPanel(
            canvas: canvas,
            rect: infoRect,
            ctx: ctx,
            pal: pal,
            st: st,
            alpha: navEase
        )
    }
}

// ============================================================================
// 6. Mode B: Keepout-Aware Multi-Screen Layout (Ninebot 4.3" / 5" / 7" & Mirrored)
//    - Cruise: Speed + Curved Brackets stay dead-center at `W * 0.5` (zero left shift!)
//    - Nav: Full-height LEFT Map + Lower-Right Essential Telemetry Box below Native Overlay
// ============================================================================

private func fwDrawKeepoutAwareCockpit(
    canvas: DashCanvas,
    stage: ResponsiveStage,
    pillarGutter: Double,
    compactEdgeGutter: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle
) {
    let m = ctx.metrics
    let sp = ctx.screen
    let W = sp.width
    let workY0 = sp.topInset
    let workY1 = dMax(workY0 + 120.0, sp.height - sp.bottomInset)
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))
    let nonNavAlpha = dClamp(1.0 - navEase * 1.65, 0.0, 1.0)

    // --- A. Cruise Layout (Dead-Centered at `W * 0.5`, ZERO Left Shift!) ---
    if nonNavAlpha > 0.02 {
        let upperRect = stage.upperFreeRect
        let heroMidX = W * 0.5
        let heroMidY = upperRect.midY

        // Available symmetrical half-span around `W * 0.5` that stays 100% clear of floating keepouts & edge pillars
        let leftClear = heroMidX - dMax(upperRect.minX, sp.leftInset + pillarGutter)
        let rightClear = dMin(upperRect.maxX, W - sp.rightInset - pillarGutter) - heroMidX
        let symHalfW = dMax(64.0, dMin(leftClear, rightClear))

        let scH = upperRect.height / 216.0
        let showBracketNums = symHalfW >= 102.0 * scH
        let showBrackets = symHalfW >= 80.0 * scH
        let horizLimit = (symHalfW - 8.0 * m.geomScale) / (showBracketNums ? 212.0 : 152.0)
        let bracketSc = dClamp(dMin((upperRect.height * 0.445) / 122.5, horizLimit), 0.36, 1.35)
        let bracketHalfH = (showBracketNums ? 122.5 : 91.1) * bracketSc

        let hasGear = ctx.fx.gearMix > 0.02
        let speedStr = dashboardSpeedText(ctx.s)
        let isThreeDigit = strLen(speedStr) >= 3
        let baseSpeedPt = isThreeDigit ? 84.0 : 106.0
        let bracketCapPt = bracketSc * (isThreeDigit ? 108.0 : 132.0)
        let speedPt = dMin(
            dMin(mSp(m, baseSpeedPt), upperRect.height * 0.48),
            showBrackets ? bracketCapPt : (symHalfW * 0.90)
        )

        // Speed digits vertically dead-centered on `heroMidY` (aligned directly with the horizontal red pointer lines!)
        canvas.save()
        canvas.setShadow(blur: 12.0 * m.geomScale, color: rgba(0.0, 0.0, 0.0, 0.90))
        fwDrawWideText(
            canvas: canvas,
            text: speedStr,
            x: heroMidX,
            y: heroMidY,
            stretchX: isThreeDigit ? 1.03 : 1.08,
            size: speedPt,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.center,
            monoDigits: true
        )
        canvas.clearShadow()
        canvas.restore()

        canvas.drawText(
            text: "km/h",
            x: heroMidX,
            y: heroMidY + speedPt * 0.46,
            size: dMax(10.5, mSp(m, 14.8) * dMin(1.0, scH * 1.05)),
            weight: DashFontWeight.semibold,
            color: rgba(226.0, 236.0, 248.0, 0.88 * nonNavAlpha),
            align: DashTextAlign.center
        )

        // Pure-character gear glyph with its bottom edge aligned flush to the bottom tips of the curved brackets
        if hasGear {
            let gearPt = dClamp(speedPt * 0.25, 13.0, 30.0)
            let gearCy = showBrackets
                ? (heroMidY + bracketHalfH - gearPt * 0.12)
                : (heroMidY + speedPt * 0.78)
            fwDrawGearGlyphText(
                canvas: canvas,
                cx: heroMidX,
                cy: gearCy,
                fontSize: gearPt,
                ctx: ctx,
                st: st,
                alpha: nonNavAlpha
            )
        }

        if showBrackets {
            fwDrawScrollingSpeedBrackets(
                canvas: canvas,
                midX: heroMidX,
                midY: heroMidY,
                sc: bracketSc,
                speedVal: dMax(0.0, ctx.s.speedKmh),
                pointerCol: st.pointerColor,
                alpha: nonNavAlpha,
                showNumbers: showBracketNums
            )
        }

        // Full-Width Middle Dual-Wing Band (respects pillar gutters & bottom keepouts)
        let midSlot = stage.midLoadSlot.rect
        let bandX0 = dMax(midSlot.minX, sp.leftInset + pillarGutter)
        let bandX1 = dMin(midSlot.maxX, W - sp.rightInset - pillarGutter)
        let bandW = dMax(180.0, bandX1 - bandX0)
        let bandMidY = midSlot.midY
        let bandH = midSlot.height
        let wingGap = mWx(m, 26.0)
        let leftWingW = (bandW - wingGap) * 0.5
        let rightWingW = bandW - wingGap - leftWingW
        let rightWingX = bandX0 + leftWingW + wingGap
        let barH = dClamp(mHy(m, 6.8), 4.2, 8.5)
        let wingSc = dMin(m.geomScale, bandH / 106.0)

        let topRowY = bandMidY - dClamp(bandH * 0.27, mHy(m, 20.0), mHy(m, 34.0))
        let botRowY = bandMidY + dClamp(bandH * 0.29, mHy(m, 22.0), mHy(m, 36.0))

        // Left Wing: Trip Distance + SOC/Battery + Horizontal Rounded Progress Bar + Voltage & Avg
        let distStr = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
        let tripNumSz = dClamp(mSp(m, 26.0), 17.5, 34.0)
        let subSz = dClamp(mSp(m, 15.5), 11.5, 20.0)
        canvas.drawText(
            text: "\(distStr) km",
            x: bandX0,
            y: topRowY,
            size: tripNumSz,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )

        if ctx.signals.hasVehicleBattery {
            let batTopStr: String
            if let rng = ctx.s.vehicleRangeKm {
                batTopStr = "\(ctx.battery.percentText) · \(roundInt(dMax(0.0, rng)))km"
            } else {
                batTopStr = ctx.battery.percentText
            }
            canvas.drawText(
                text: batTopStr,
                x: bandX0 + leftWingW,
                y: topRowY + mHy(m, 2.0),
                size: dClamp(mSp(m, 18.0), 12.5, 24.0),
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 69.0, 58.0, st.lowPulse * nonNavAlpha)
                    : rgba(60.0, 230.0, 105.0, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "极速 \(fmt1(dMax(0.0, ctx.s.maxSpeedKmh)))",
                x: bandX0 + leftWingW,
                y: topRowY + mHy(m, 2.0),
                size: subSz,
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSecondary, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }

        fwFillRoundedRect(canvas: canvas, x: bandX0, y: bandMidY - barH * 0.5, w: leftWingW, h: barH, radius: barH * 0.5, color: rgba(60.0, 70.0, 88.0, 0.92 * nonNavAlpha))
        fwStrokeRoundedRect(canvas: canvas, x: bandX0, y: bandMidY - barH * 0.5, w: leftWingW, h: barH, radius: barH * 0.5, color: rgba(255.0, 255.0, 255.0, 0.12 * nonNavAlpha), lineWidth: 1.0)
        let leftRatio = ctx.signals.hasVehicleBattery
            ? dClamp(ctx.fx.batFrac, 0.04, 1.0)
            : dClamp(ctx.fx.speedFrac, 0.04, 1.0)
        let leftBarCol = st.isLowSoc
            ? rgba(255.0, 69.0, 58.0, st.lowPulse * nonNavAlpha)
            : (ctx.signals.hasVehicleBattery ? rgba(60.0, 230.0, 105.0, nonNavAlpha) : rgba(255.0, 255.0, 255.0, nonNavAlpha))
        fwFillRoundedRect(canvas: canvas, x: bandX0, y: bandMidY - barH * 0.5, w: dMax(barH, leftWingW * leftRatio), h: barH, radius: barH * 0.5, color: leftBarCol)

        let avgStr = fmt1(dMax(0.0, ctx.s.avgSpeedKmh))
        if let vt = ctx.battery.voltageText {
            canvas.drawText(
                text: vt,
                x: bandX0,
                y: botRowY,
                size: dClamp(mSp(m, 18.0), 13.0, 23.0),
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 108.0, 102.0, nonNavAlpha)
                    : rgba(226.0, 238.0, 252.0, nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
            canvas.drawText(
                text: "均速 \(avgStr)",
                x: bandX0 + leftWingW,
                y: botRowY,
                size: subSz,
                weight: DashFontWeight.semibold,
                color: withAlpha(pal.textMuted, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "均速 \(avgStr) km/h",
                x: bandX0,
                y: botRowY,
                size: subSz,
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSecondary, nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        }

        // Right Wing: Power/G Title + Signature 66%-Zero-Point Bidirectional Stepless Bar + Giant Integer Watts
        let rightWingMaxX = rightWingX + rightWingW
        canvas.drawText(
            text: fwPowerTitleText(ctx: ctx, st: st),
            x: rightWingMaxX,
            y: topRowY + mHy(m, 2.0),
            size: dClamp(mSp(m, 17.5), 12.5, 23.0),
            weight: DashFontWeight.bold,
            color: fwPowerTitleColor(ctx: ctx, st: st, alpha: nonNavAlpha),
            align: DashTextAlign.right
        )

        if ctx.fx.powerMix >= 0.5 {
            let pk = dMax(ctx.s.peakPowerWatts, dMax(0.0, ctx.s.vehiclePowerWatts ?? 0.0))
            if pk >= 80.0 {
                canvas.drawText(
                    text: "峰值 \(roundInt(pk)) W",
                    x: rightWingX,
                    y: topRowY + mHy(m, 2.0),
                    size: subSz,
                    weight: DashFontWeight.semibold,
                    color: withAlpha(pal.textMuted, nonNavAlpha),
                    align: DashTextAlign.left,
                    monoDigits: true
                )
            }
        }

        fwDrawSteplessPowerBar(
            canvas: canvas,
            x: rightWingX,
            midY: bandMidY,
            w: rightWingW,
            h: barH,
            sc: wingSc,
            ctx: ctx,
            alpha: nonNavAlpha,
            rightwardDrive: false
        )

        fwDrawPowerReadoutText(
            canvas: canvas,
            rightX: rightWingMaxX,
            y: botRowY,
            numSize: dClamp(mSp(m, 29.0), 18.5, 38.0),
            unitSize: dClamp(mSp(m, 16.0), 11.5, 21.0),
            ctx: ctx,
            st: st,
            alpha: nonNavAlpha
        )

        // Bottom Hairline Bar (Clock + Weather + Frameless 17.5pt TPMS + Mode Tag)
        let lowLeft = stage.lowerLeftSlot.rect
        let lowRight = stage.lowerRightSlot.rect
        let botX0 = dMax(lowLeft.minX, sp.leftInset + pillarGutter)
        let botX1 = dMin(lowRight.maxX, W - sp.rightInset - pillarGutter)
        let botW = dMax(180.0, botX1 - botX0)
        let botLineY = lowLeft.minY + mHy(m, 2.0)
        let botBarH = dMax(28.0, workY1 - botLineY)

        fwDrawBottomHairlineBar(
            canvas: canvas,
            x: botX0,
            lineY: botLineY,
            w: botW,
            h: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            showClockLeft: true
        )
    }

    // --- B. Navigation Mode: Full-Height LEFT Map + Lower-Right Compact Essential Vehicle Info ---
    if navEase > 0.02 {
        let navPadV = dMax(4.0, 5.0 * m.heightScale)
        let navTopY = workY0 + navPadV
        let navBotY = workY1 - navPadV
        let navH = dMax(110.0, navBotY - navTopY)
        let gapX = dMax(8.0, 10.0 * m.geomScale)

        let leftBound = sp.leftInset + pillarGutter
        let rightBound = W - sp.rightInset - compactEdgeGutter

        var navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, (rightBound - leftBound) * 0.68), height: navH)
        var infoRect = DashRect(x: navRect.maxX + gapX, y: navTopY + navH * 0.45, width: dMax(90.0, rightBound - navRect.maxX - gapX), height: navH * 0.55)
        var slideSign = -1.0
        var sepX = navRect.maxX + gapX * 0.5
        var sepY0 = infoRect.minY
        var sepY1 = infoRect.maxY

        if let fk = sp.floatingKeepout {
            if sp.floatingAnchor == KeepoutAnchor.topRight {
                // Standard Ninebot (5" / 4.3" / 7"): FULL-HEIGHT LEFT Map + Lower-Right Info Panel below `fk`
                let mapRight = fk.minX - gapX
                navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, mapRight - leftBound), height: navH)
                let infoTop = fk.maxY + dMax(5.0, 6.0 * m.heightScale)
                infoRect = DashRect(
                    x: fk.minX + 2.0,
                    y: infoTop,
                    width: dMax(88.0, rightBound - (fk.minX + 2.0)),
                    height: dMax(90.0, navBotY - infoTop)
                )
                slideSign = -1.0
                sepX = fk.minX - gapX * 0.45
                sepY0 = infoTop + 4.0
                sepY1 = navBotY - 4.0
            } else if sp.floatingAnchor == KeepoutAnchor.topLeft {
                // Mirrored Top-Left Keepout: FULL-HEIGHT RIGHT Map + Lower-Left Info Panel below `fk`
                let mapLeft = fk.maxX + gapX
                let rightNavEdge = W - sp.rightInset - pillarGutter
                navRect = DashRect(x: mapLeft, y: navTopY, width: dMax(140.0, rightNavEdge - mapLeft), height: navH)
                let infoTop = fk.maxY + dMax(5.0, 6.0 * m.heightScale)
                let infoLeft = sp.leftInset + compactEdgeGutter
                infoRect = DashRect(
                    x: infoLeft,
                    y: infoTop,
                    width: dMax(88.0, fk.maxX - infoLeft),
                    height: dMax(90.0, navBotY - infoTop)
                )
                slideSign = 1.0
                sepX = fk.maxX + gapX * 0.45
                sepY0 = infoTop + 4.0
                sepY1 = navBotY - 4.0
            } else if sp.floatingAnchor == KeepoutAnchor.bottomRight {
                // Bottom-Right Keepout: FULL-HEIGHT LEFT Map + Upper-Right Info Panel above `fk`
                let mapRight = fk.minX - gapX
                navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, mapRight - leftBound), height: navH)
                let infoBot = fk.minY - dMax(5.0, 6.0 * m.heightScale)
                infoRect = DashRect(
                    x: fk.minX + 2.0,
                    y: navTopY,
                    width: dMax(88.0, rightBound - (fk.minX + 2.0)),
                    height: dMax(90.0, infoBot - navTopY)
                )
                slideSign = -1.0
                sepX = fk.minX - gapX * 0.45
                sepY0 = navTopY + 4.0
                sepY1 = infoBot - 4.0
            }
        }

        let navSlot = SlotPlacement(
            rect: navRect,
            alpha: navEase,
            scale: 0.96 + 0.04 * navEase
        )
        drawNavViewportWidget(
            canvas: canvas,
            slot: navSlot,
            slideOffsetX: slideSign * 16.0 * m.geomScale * (1.0 - navEase),
            ctx: ctx,
            pal: pal,
            frameStyle: NavFrameStyle.seamlessVignette
        )

        // Subtle vertical divider between full-height map and compact essential vehicle info panel
        canvas.drawLine(
            x1: sepX,
            y1: sepY0,
            x2: sepX,
            y2: sepY1,
            color: rgba(255.0, 255.0, 255.0, 0.14 * navEase),
            width: 1.2,
            cap: DashLineCap.round
        )

        fwDrawCompactNavTelemetryPanel(
            canvas: canvas,
            rect: infoRect,
            ctx: ctx,
            pal: pal,
            st: st,
            alpha: navEase
        )
    }
}

// ============================================================================
// 7. Public Main Theme Entry (`// entry: drawMiSportTheme`)
// ============================================================================

public func drawMiSportTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "misport",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let sp = ctx.screen
    let m = ctx.metrics
    let W = sp.width
    let H = sp.height
    let u = m.geomScale

    let st = fwResolveStyle(ctx: ctx)
    let pal = fwMakePalette(st: st)
    let breath = 0.93 + 0.07 * dSin(fwPeriodicRad(now: ctx.now, periodSec: 6.5))

    let hasFloatingKeepout = sp.floatingAnchor != KeepoutAnchor.none && sp.floatingKeepout != nil
    let workX0 = sp.leftInset
    let workX1 = dMax(workX0 + 160.0, W - sp.rightInset)
    let workY0 = sp.topInset
    let workY1 = dMax(workY0 + 120.0, H - sp.bottomInset)
    let workH = workY1 - workY0

    // Clean frameless outer padding (reclaimed after removing side light bars!)
    let edgeGutter = dClamp(W * 0.018, 10.0 * u, 22.0 * u)
    let compactEdgeGutter = dClamp(W * 0.012, 6.0 * u, 14.0 * u)

    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))

    // --- LAYER 1 (Pure OLED Pitch-Black `#000000` or User Custom Static Wallpaper + Safety Scrim) ---
    let hasWallpaper = drawThemeBackdrop(canvas: canvas, ctx: ctx, fallbackOuterColor: pal.bgPrimary)

    let botLineY = hasFloatingKeepout
        ? (stage.lowerLeftSlot.rect.minY + mHy(m, 2.0))
        : (workY1 - dClamp(workH * 0.135, 38.0 * u, 60.0 * u))

    var horizonCeilingY = workY0
    if sp.floatingAnchor == KeepoutAnchor.topRight || sp.floatingAnchor == KeepoutAnchor.topLeft {
        if let fk = sp.floatingKeepout {
            horizonCeilingY = dLerp(fk.maxY + 2.0, workY0, navEase)
        }
    }

    // --- LAYER 2 (Strictly Clipped Inside `clipOutKeepouts()`: Lower-Half Gear Horizon FX + HUD) ---
    canvas.save()
    canvas.clipOutKeepouts()

    fwDrawGearShiftLayer(
        canvas: canvas,
        W: W,
        H: H,
        horizonCeilingY: horizonCeilingY,
        botLineY: botLineY,
        workY1: workY1,
        navEase: navEase,
        floatingAnchor: sp.floatingAnchor,
        pal: pal,
        st: st,
        breath: breath,
        u: u,
        hasWallpaper: hasWallpaper
    )

    if hasFloatingKeepout {
        fwDrawKeepoutAwareCockpit(
            canvas: canvas,
            stage: stage,
            pillarGutter: edgeGutter,
            compactEdgeGutter: compactEdgeGutter,
            ctx: ctx,
            pal: pal,
            st: st
        )
    } else {
        let stageX = workX0 + edgeGutter
        let stageRight = workX1 - edgeGutter
        let stageW = dMax(240.0, stageRight - stageX)
        let topBarY = workY0 + dMax(4.0, workH * 0.022)
        let topBarH = dClamp(workH * 0.108, 36.0 * u, 58.0 * u)
        let stageTop = topBarY + topBarH + 4.0 * m.heightScale
        let stageH = dMax(130.0, botLineY - stageTop)
        let botBarH = dMax(28.0, workY1 - botLineY)

        fwDrawFullScreenCockpit(
            canvas: canvas,
            stageX: stageX,
            stageTop: stageTop,
            stageW: stageW,
            stageH: stageH,
            workY0: workY0,
            workY1: workY1,
            topBarY: topBarY,
            topBarH: topBarH,
            botLineY: botLineY,
            botBarH: botBarH,
            ctx: ctx,
            pal: pal,
            st: st
        )
    }

    canvas.restore()
}

// ============================================================================
// 8. Pluggable Custom Nitro Effect (`// nitroEntry: drawMiSportNitro`)
//    Signature Golden Dot-Matrix + Wide-Field Perspective Warp Streaks
// ============================================================================

public func drawMiSportNitro(
    canvas: DashCanvas,
    ctx: NitroEffectContext
) {
    let fx = ctx.fx
    let activeMix = dClamp(fx.activeMix, 0.0, 1.0)
    let strobeMix = dClamp(fx.strobeMix, 0.0, 1.0)
    if activeMix <= 0.01 && strobeMix <= 0.01 {
        return
    }

    let sp = ctx.screen
    let W = sp.width
    let H = sp.height
    if W < 64.0 || H < 64.0 {
        return
    }
    let u = ctx.metrics.geomScale
    let scheme = ctx.scheme
    // Continuous monotonic clock (`fx.effectTime`) gives high-speed hyperdrive rush with ZERO teleport snaps
    let t = fx.didSnap ? 0.65 : fx.effectTime
    let spdFactor = dClamp(0.85 + 0.40 * fx.smoothedIntensity, 0.80, 1.30)

    // Focal point stays dead-centered at `W * 0.5` behind the speedometer on both Ninebot and full-screen profiles
    let cx = W * 0.5
    var cy = H * 0.47
    if sp.floatingAnchor != KeepoutAnchor.none {
        if let fk = sp.floatingKeepout {
            if sp.floatingAnchor == KeepoutAnchor.topRight || sp.floatingAnchor == KeepoutAnchor.topLeft {
                cy = (sp.topInset + fk.maxY) * 0.5
            } else {
                cy = H * 0.44
            }
        }
    }

    // Color triad: iconic SU7 Ultra 24K solar gold when user picks gold, or seamless user Nitro palette
    let useGoldDefault = ctx.s.nitro.colorId == "gold" || ctx.s.nitro.colorId.isEmpty
    let dotCoreCol: DashColor
    let tailCol: DashColor
    let rayColA: DashColor
    let rayColB: DashColor
    if scheme.isPrism {
        let h0 = dRem(t * 0.28 + 0.08, 1.0)
        dotCoreCol = nitroPrismColor(hueTurn: h0, sat: 0.42, bri: 1.0)
        tailCol = nitroPrismColor(hueTurn: h0 + 0.14, sat: 0.90, bri: 1.0)
        rayColA = nitroPrismColor(hueTurn: h0 + 0.28, sat: 0.85, bri: 1.0)
        rayColB = nitroPrismColor(hueTurn: h0 + 0.50, sat: 0.88, bri: 1.0)
    } else if useGoldDefault {
        dotCoreCol = rgba(255.0, 232.0, 128.0)
        tailCol = rgba(255.0, 148.0, 16.0)
        rayColA = rgba(255.0, 228.0, 142.0)
        rayColB = rgba(255.0, 154.0, 26.0)
    } else {
        dotCoreCol = scheme.streakCoreDark
        tailCol = scheme.streakSecDark
        rayColA = scheme.streakPriDark
        rayColB = scheme.streakDeepDark
    }

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))

    // 1. Crisp Ignition Flash Bloom
    if fx.ignitionFlash > 0.02 {
        canvas.drawRadialGlow(
            cx: cx,
            cy: cy,
            radius: dMax(W, H) * 0.60,
            innerColor: withAlpha(dotCoreCol, 0.28 * fx.ignitionFlash),
            outerColor: withAlpha(tailCol, 0.0)
        )
    }

    // 2. Energetic Breathing Peripheral Atmosphere (smooth sine pulse — zero harsh strobe flicker)
    let chargeBreath = 0.42 + 0.58 * (0.5 + 0.5 * dSin(t * DASH_PI * 2.0 * 2.20))
    let steadyBreath = 0.72 + 0.28 * (0.5 + 0.5 * dSin(t * DASH_PI * 2.0 * 1.45))
    let edgePulse = dClamp(strobeMix * chargeBreath * 0.85 + activeMix * steadyBreath * 0.78, 0.0, 0.95)
    if edgePulse > 0.02 {
        let washW = dClamp(86.0 * u, 46.0, 126.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: washW, height: H),
            x1: 0.0,
            y1: H * 0.5,
            x2: washW,
            y2: H * 0.5,
            colors: [withAlpha(tailCol, 0.34 * edgePulse), withAlpha(tailCol, 0.0)],
            locations: [0.0, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: W - washW, y: 0.0, width: washW, height: H),
            x1: W,
            y1: H * 0.5,
            x2: W - washW,
            y2: H * 0.5,
            colors: [withAlpha(tailCol, 0.34 * edgePulse), withAlpha(tailCol, 0.0)],
            locations: [0.0, 1.0]
        )
    }

    // 3. 34 Brisk Continuous Perspective Warp Streaks (exhilarating 1.45..2.25/s rush, ZERO teleport!)
    let maxRx = dMax(W - cx, cx) * 1.04
    let maxRy = dMax(H - cy, cy) * 1.06
    let fxAlpha = activeMix * (1.0 - dClamp(ctx.reactiveFX.navMix, 0.0, 1.0) * 0.55)
    if fxAlpha > 0.02 {
        let streakCount = 34
        for i in 0..<streakCount {
            let angle = (toDouble(i) / toDouble(streakCount)) * DASH_PI * 2.0 + 0.08
            let cosA = dCos(angle)
            let sinA = dSin(angle)
            let horizBias = 0.56 + 0.44 * dAbs(cosA)
            let seed = hashUnit(i, 71)
            let rate = (1.45 + seed * 0.80) * spdFactor
            let pRaw = dRem(t * rate + seed, 1.0)
            let pNorm = pRaw < 0.0 ? pRaw + 1.0 : pRaw
            let pCurve = pNorm * fwSqrt(pNorm)
            let rNorm0 = dLerp(0.30, 0.85, pCurve)
            let lenNorm = (0.11 + 0.20 * pCurve) * spdFactor
            let rNorm1 = dMin(1.06, rNorm0 + lenNorm)
            if rNorm1 <= rNorm0 + 0.02 {
                continue
            }

            let x0 = cx + cosA * maxRx * rNorm0
            let y0 = cy + sinA * maxRy * rNorm0 * 0.92
            let x1 = cx + cosA * maxRx * rNorm1
            let y1 = cy + sinA * maxRy * rNorm1 * 0.92

            let midNy = dAbs((y0 + y1) * 0.5 - cy) / dMax(1.0, maxRy)
            let midNx = dAbs((x0 + x1) * 0.5 - cx) / dMax(1.0, maxRx)
            let wingSoft = (midNy < 0.34 && midNx > 0.34 && midNx < 0.88) ? 0.32 : 1.0

            let sFade = dSin(pNorm * DASH_PI) * fxAlpha * horizBias * wingSoft
            if sFade < 0.03 {
                continue
            }

            let lw = dMax(1.2, (1.05 + pNorm * 1.85) * u)
            let col = i % 3 == 0 ? withAlpha(rayColA, sFade * 0.68) : withAlpha(rayColB, sFade * 0.56)
            canvas.drawLine(x1: x0, y1: y0, x2: x1, y2: y1, color: col, width: lw, cap: DashLineCap.round)
        }

        // 4. Crisp Perspective Dot-Matrix with Brisk 2.65 Hz Outward Energy Waves (punchy yet smooth)
        let stepX = dMax(21.0, 28.0 * u)
        let stepY = dMax(19.0, 24.0 * u)
        let cols = iClamp(floorInt(maxRx / stepX), 4, 20)
        let rows = iClamp(floorInt(maxRy / stepY), 3, 13)
        let waveRad = t * DASH_PI * 2.0 * 2.65 * spdFactor

        for r in (-rows)...rows {
            let dy = toDouble(r) * stepY
            let ny = dy / dMax(1.0, maxRy)
            let nySq = ny * ny
            if nySq > 1.04 {
                continue
            }
            for c in (-cols)...cols {
                let dx = toDouble(c) * stepX
                let nx = dx / dMax(1.0, maxRx)
                let radSq = nx * nx + nySq
                if radSq > 1.04 || radSq < 0.105 {
                    continue
                }

                let dist = fwSqrt(radSq)
                let waveRaw = 0.5 + 0.5 * dSin(dist * 7.2 - waveRad)
                let wave = 0.32 + 0.68 * (waveRaw * waveRaw)
                let edgeFade = smoothstep(1.04 - dist)
                let centerClear = smoothstep((dist - 0.30) / 0.21)
                let wingBandDamp = (dAbs(ny) < 0.29 && dAbs(nx) > 0.36 && dAbs(nx) < 0.86) ? 0.42 : 1.0
                let dotAlpha = fxAlpha * edgeFade * centerClear * wingBandDamp * (0.38 + 0.62 * wave)
                if dotAlpha < 0.04 {
                    continue
                }

                let px = cx + dx
                let py = cy + dy
                let dotR = (1.85 + 1.55 * wave) * u * (0.86 + 0.34 * dist)
                let stretch = (7.0 + 13.5 * dist * dist) * spdFactor * u
                let tailX = px + nx * stretch
                let tailY = py + ny * stretch * 0.62

                canvas.drawLine(
                    x1: px,
                    y1: py,
                    x2: tailX,
                    y2: tailY,
                    color: withAlpha(tailCol, dMin(0.76, dotAlpha * 0.72)),
                    width: dMax(1.2, dotR * 1.25),
                    cap: DashLineCap.round
                )
                canvas.fillCircle(
                    cx: px,
                    cy: py,
                    radius: dotR,
                    color: withAlpha(dotCoreCol, dMin(0.95, dotAlpha * 1.02))
                )
            }
        }
    }

    canvas.restore()
}
