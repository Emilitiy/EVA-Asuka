// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Fan-Made Tribute Notice: GPL-3.0-only applies solely to the original Live2D rigging, particle choreography,
// and HUD rendering source code in this file. Character concepts ("Kuromi" / "Baku" / "库洛米" / "巴库")
// are fan-made non-commercial tributes inspired by Sanrio.

import Foundation

// @ninebot-theme
// id: kuromi
// name: 库洛米 · 甜酷日记
// shortTag: Live2D 甜心
// subtitle: 三丽鸥少女粉黑壁纸 · 换挡百变萌系表情 · 生气炸毛氮气爆发
// description: 专为女生打造的粉黑甜酷三丽鸥库洛米 Live2D 动态壁纸主题：草莓牛奶粉梦幻格纹蕾丝壁纸配巴库与魔法甜品挂件，多层骨骼驱动库洛米双耳、蝴蝶结、小恶魔尾巴与呼吸眨眼；实车切档联动切换软萌打盹、乖巧甜笑、俏皮 Wink、傲娇坏笑、星眸与爱心眼等百变表情（头顶粉色骷髅同步变脸），开启氮气瞬间化身为握拳咬牙、头冒十字青筋的超萌生气炸毛冲刺形态。
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// version: 1.0.0
// appearance: light
// brands: all
// screens: all
// tags: minimal, navigation
// entry: drawKuromiTheme
// nitroEntry: drawKuromiNitro
// nitroOpaqueTakeover: false
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// usesGear: true
// customWallpaper: true

// MARK: - Gear Mood & Color Styling

// Strictly dt-integrated continuous animation bus (NEVER multiply epoch clock `now` by variable frequency!)
private final class KuromiAnimBus {
    var lastStamp: Double = -1.0
    var animTime: Double = 0.0
    var heartTravel: Double = 148.0
    var ginghamDrift: Double = 0.0
    var earPhase: Double = 0.0
    var tailPhase: Double = 0.0
    var earTiltSmooth: Double = 0.0
    var headTiltSmooth: Double = 0.0
    var armLiftSmooth: Double = 0.0
    init() {}
}

private let gKuromiBus = KuromiAnimBus()

private func kmStepAnimBus(ctx: DashThemeContext, mood: KuromiResolvedMood) {
    let now = ctx.now
    let rawDt = gKuromiBus.lastStamp < 0.0 ? 0.0 : (now - gKuromiBus.lastStamp)
    gKuromiBus.lastStamp = now

    if ctx.fx.didSnap || rawDt <= 0.0 || rawDt > 1.0 {
        gKuromiBus.earTiltSmooth = mood.active.earTiltDeg
        gKuromiBus.headTiltSmooth = mood.active.headTiltDeg
        gKuromiBus.armLiftSmooth = mood.active.armLiftDeg
        return
    }

    let dt = dClamp(rawDt, 0.0, 0.10)
    let sf = dClamp(ctx.fx.speedFrac, 0.0, 1.0)
    let angry = mood.angryMix

    gKuromiBus.animTime += dt
    gKuromiBus.heartTravel += dt * (18.0 + 28.0 * sf + 24.0 * angry)
    gKuromiBus.ginghamDrift += dt * (5.5 + 6.0 * sf)
    gKuromiBus.earPhase += dt * (2.1 + 1.6 * sf + 2.8 * angry)
    let wagFreq = dLerp(mood.active.wagSpeed, 2.8, angry)
    gKuromiBus.tailPhase += dt * (wagFreq * 2.1)

    gKuromiBus.earTiltSmooth = reactiveExpEase(gKuromiBus.earTiltSmooth, mood.active.earTiltDeg, dt, 0.20)
    gKuromiBus.headTiltSmooth = reactiveExpEase(gKuromiBus.headTiltSmooth, mood.active.headTiltDeg, dt, 0.22)
    gKuromiBus.armLiftSmooth = reactiveExpEase(gKuromiBus.armLiftSmooth, mood.active.armLiftDeg, dt, 0.20)
}

private struct KuromiMoodProfile {
    let key: String
    let badgeTitle: String
    let faceSprite: String
    let allowBlink: Bool
    let bgTop: DashColor
    let bgMid: DashColor
    let bgBot: DashColor
    let accent: DashColor
    let accentDeep: DashColor
    let glow: DashColor
    let earTiltDeg: Double
    let headTiltDeg: Double
    let armLiftDeg: Double
    let wagSpeed: Double
    let wagAmpDeg: Double
}

private struct KuromiResolvedMood {
    let active: KuromiMoodProfile
    let isShifting: Bool
    let shiftRaw: Double
    let shiftPulse: Double
    let angryMix: Double
    let bgTop: DashColor
    let bgMid: DashColor
    let bgBot: DashColor
    let accent: DashColor
    let accentDeep: DashColor
    let glow: DashColor
    let ink: DashColor
    let inkSoft: DashColor
    let white: DashColor
}

private func kmPeriodicRad(_ now: Double, _ periodSec: Double) -> Double {
    let p = dMax(0.05, periodSec)
    let cyc = dRem(dAbs(now), p)
    return (cyc / p) * DASH_PI * 2.0
}

// Exact 2D Forward Kinematics on shared 440x496 rig sheet so rotated/scaled joints never detach
private func kmChildJoint(
    _ pCx: Double,
    _ pCy: Double,
    _ pAx: Double,
    _ pAy: Double,
    _ pRotDeg: Double,
    _ pSx: Double,
    _ pSy: Double,
    _ cAx: Double,
    _ cAy: Double,
    _ spriteW: Double,
    _ spriteH: Double
) -> DashPoint {
    let dxL = (cAx - pAx) * spriteW * pSx
    let dyL = (cAy - pAy) * spriteH * pSy
    let rad = pRotDeg * DASH_PI / 180.0
    let ca = dCos(rad)
    let sa = dSin(rad)
    return DashPoint(
        x: pCx + dxL * ca - dyL * sa,
        y: pCy + dxL * sa + dyL * ca
    )
}

// Plush round-join Sanrio sticker text (uses 8-way circular cap-round outline for large hero numbers so CoreText never shoots acute miter spikes on '2'/'4'/'7'!)
private func kmDrawStickerText(
    canvas: DashCanvas,
    text: String,
    x: Double,
    y: Double,
    size: Double,
    weight: DashFontWeight,
    fill: DashColor,
    stroke: DashColor,
    strokePct: Double,
    align: DashTextAlign,
    monoDigits: Bool = false,
    glow: DashColor? = nil,
    kern: Double = 0.0
) {
    if strokePct > 0.01 {
        if size >= 44.0 {
            let rad = dMax(1.6, size * (strokePct / 235.0))
            if let g = glow {
                canvas.drawText(
                    text: text, x: x, y: y, size: size, weight: weight, color: stroke,
                    align: align, monoDigits: monoDigits, glowColor: g, skew: 0.0, kern: kern
                )
            }
            for dir in 0..<8 {
                let ang = toDouble(dir) * (DASH_PI * 0.25)
                canvas.drawText(
                    text: text,
                    x: x + dCos(ang) * rad,
                    y: y + dSin(ang) * rad,
                    size: size,
                    weight: weight,
                    color: stroke,
                    align: align,
                    monoDigits: monoDigits,
                    glowColor: nil,
                    skew: 0.0,
                    kern: kern
                )
            }
        } else {
            canvas.drawText(
                text: text,
                x: x,
                y: y,
                size: size,
                weight: weight,
                color: stroke,
                align: align,
                monoDigits: monoDigits,
                glowColor: glow,
                skew: 0.0,
                kern: kern,
                strokeColor: stroke,
                strokeWidthPercent: dMin(9.5, strokePct)
            )
        }
    }
    canvas.drawText(
        text: text,
        x: x,
        y: y,
        size: size,
        weight: weight,
        color: fill,
        align: align,
        monoDigits: monoDigits,
        glowColor: nil,
        skew: 0.0,
        kern: kern,
        strokeColor: nil,
        strokeWidthPercent: 0.0
    )
}

// MARK: - Cute Vector Ornaments (Hearts, Sparkles, Ribbons, Anger Marks, Lace)

private func kmDrawHeart(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    size: Double,
    fill: DashColor,
    stroke: DashColor? = nil,
    lineWidth: Double = 0.0
) {
    let s = size
    let p = DashPath()
    p.moveTo(cx, cy + s * 0.86)
    p.quadTo(cx - s * 1.24, cy + s * 0.14, cx - s * 0.88, cy - s * 0.56)
    p.quadTo(cx - s * 0.50, cy - s * 1.04, cx, cy - s * 0.36)
    p.quadTo(cx + s * 0.50, cy - s * 1.04, cx + s * 0.88, cy - s * 0.56)
    p.quadTo(cx + s * 1.24, cy + s * 0.14, cx, cy + s * 0.86)
    p.close()
    canvas.fillPath(path: p, color: fill)
    if let sc = stroke, lineWidth > 0.1 {
        canvas.strokePath(path: p, color: sc, lineWidth: lineWidth, cap: .round, join: .round, dash: nil)
    }
}

private func kmDrawSparkle4(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    rx: Double,
    ry: Double,
    color: DashColor
) {
    let irx = rx * 0.24
    let iry = ry * 0.24
    let p = DashPath()
    p.moveTo(cx, cy - ry)
    p.lineTo(cx + irx, cy - iry)
    p.lineTo(cx + rx, cy)
    p.lineTo(cx + irx, cy + iry)
    p.lineTo(cx, cy + ry)
    p.lineTo(cx - irx, cy + iry)
    p.lineTo(cx - rx, cy)
    p.lineTo(cx - irx, cy - iry)
    p.close()
    canvas.fillPath(path: p, color: color)
}

private func kmDrawMiniSkull(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    fill: DashColor,
    eyeColor: DashColor
) {
    canvas.fillCircle(cx: cx, cy: cy, radius: r, color: fill)
    let tw = r * 0.28
    let th = r * 0.42
    let ty = cy + r * 0.72
    canvas.fillRect(rect: DashRect(x: cx - r * 0.46, y: ty, width: tw, height: th), color: fill)
    canvas.fillRect(rect: DashRect(x: cx - tw * 0.5, y: ty, width: tw, height: th), color: fill)
    canvas.fillRect(rect: DashRect(x: cx + r * 0.46 - tw, y: ty, width: tw, height: th), color: fill)
    canvas.fillCircle(cx: cx - r * 0.36, cy: cy + r * 0.12, radius: r * 0.20, color: eyeColor)
    canvas.fillCircle(cx: cx + r * 0.36, cy: cy + r * 0.12, radius: r * 0.20, color: eyeColor)
}

private func kmDrawAngerVein(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    radius: Double,
    rotDeg: Double,
    color: DashColor,
    outline: DashColor?,
    lineWidth: Double
) {
    let baseRad = rotDeg * DASH_PI / 180.0
    let gap = radius * 0.26
    let span = radius * 0.96
    for q in 0..<4 {
        let ang = baseRad + toDouble(q) * (DASH_PI * 0.5)
        let ca = dCos(ang)
        let sa = dSin(ang)
        let p1x = cx + gap * ca - (-span) * sa
        let p1y = cy + gap * sa + (-span) * ca
        let cpx = cx + (gap * 1.18) * ca - (-gap * 1.18) * sa
        let cpy = cy + (gap * 1.18) * sa + (-gap * 1.18) * ca
        let p2x = cx + span * ca - (-gap) * sa
        let p2y = cy + span * sa + (-gap) * ca
        let path = DashPath()
        path.moveTo(p1x, p1y)
        path.quadTo(cpx, cpy, p2x, p2y)
        if let oc = outline {
            canvas.strokePath(path: path, color: oc, lineWidth: lineWidth + 2.6, cap: .round, join: .round, dash: nil)
        }
        canvas.strokePath(path: path, color: color, lineWidth: lineWidth, cap: .round, join: .round, dash: nil)
    }
}

private func kmFillRoundedShape(
    canvas: DashCanvas,
    rect: DashRect,
    radius: Double,
    fill: DashColor,
    stroke: DashColor? = nil,
    lineWidth: Double = 0.0
) {
    let p = DashPath()
    p.addRoundedRect(rect, radius)
    canvas.fillPath(path: p, color: fill)
    if let sc = stroke, lineWidth > 0.1 {
        canvas.strokePath(path: p, color: sc, lineWidth: lineWidth, cap: .round, join: .round, dash: nil)
    }
}

// MARK: - Gear Mood Profiles ("切档是换表情")

private func kmMoodForGearLabel(_ label: String) -> KuromiMoodProfile {
    if label == "A" || label == "P" || label == "0" {
        return KuromiMoodProfile(
            key: "A",
            badgeTitle: "软萌打盹",
            faceSprite: "kuromi_face_sleepy",
            allowBlink: false,
            bgTop: rgba(255.0, 206.0, 224.0),
            bgMid: rgba(255.0, 224.0, 236.0),
            bgBot: rgba(248.0, 214.0, 238.0),
            accent: rgba(242.0, 122.0, 168.0),
            accentDeep: rgba(204.0, 76.0, 128.0),
            glow: rgba(255.0, 162.0, 198.0),
            earTiltDeg: -5.2,
            headTiltDeg: 3.6,
            armLiftDeg: -4.0,
            wagSpeed: 0.75,
            wagAmpDeg: 6.0
        )
    } else if label == "E" || label == "1" {
        return KuromiMoodProfile(
            key: "E",
            badgeTitle: "乖巧甜心",
            faceSprite: "kuromi_face_sweet",
            allowBlink: true,
            bgTop: rgba(255.0, 194.0, 218.0),
            bgMid: rgba(255.0, 218.0, 233.0),
            bgBot: rgba(255.0, 236.0, 245.0),
            accent: rgba(255.0, 108.0, 162.0),
            accentDeep: rgba(214.0, 68.0, 124.0),
            glow: rgba(255.0, 150.0, 192.0),
            earTiltDeg: 0.0,
            headTiltDeg: -1.4,
            armLiftDeg: 4.0,
            wagSpeed: 1.15,
            wagAmpDeg: 10.5
        )
    } else if label == "D" || label == "C" || label == "2" {
        let tag = label == "C" ? "俏皮巡航" : "俏皮Wink"
        return KuromiMoodProfile(
            key: label,
            badgeTitle: tag,
            faceSprite: "kuromi_face_wink",
            allowBlink: false,
            bgTop: rgba(255.0, 184.0, 214.0),
            bgMid: rgba(250.0, 208.0, 238.0),
            bgBot: rgba(241.0, 216.0, 255.0),
            accent: rgba(248.0, 96.0, 164.0),
            accentDeep: rgba(196.0, 64.0, 138.0),
            glow: rgba(236.0, 146.0, 255.0),
            earTiltDeg: 2.8,
            headTiltDeg: -3.6,
            armLiftDeg: 11.5,
            wagSpeed: 1.55,
            wagAmpDeg: 13.5
        )
    } else if label == "S" || label == "F" || label == "3" {
        return KuromiMoodProfile(
            key: label,
            badgeTitle: "甜酷坏笑",
            faceSprite: "kuromi_face_smirk",
            allowBlink: true,
            bgTop: rgba(252.0, 172.0, 208.0),
            bgMid: rgba(244.0, 194.0, 234.0),
            bgBot: rgba(232.0, 196.0, 252.0),
            accent: rgba(242.0, 74.0, 148.0),
            accentDeep: rgba(186.0, 48.0, 118.0),
            glow: rgba(255.0, 118.0, 182.0),
            earTiltDeg: 4.5,
            headTiltDeg: 2.5,
            armLiftDeg: 15.0,
            wagSpeed: 1.95,
            wagAmpDeg: 16.0
        )
    } else if label == "X1" || label == "x1" || label == "4" {
        return KuromiMoodProfile(
            key: label,
            badgeTitle: "星眸雀跃",
            faceSprite: "kuromi_face_star",
            allowBlink: true,
            bgTop: rgba(248.0, 168.0, 214.0),
            bgMid: rgba(238.0, 188.0, 244.0),
            bgBot: rgba(224.0, 196.0, 255.0),
            accent: rgba(232.0, 78.0, 172.0),
            accentDeep: rgba(172.0, 52.0, 138.0),
            glow: rgba(255.0, 206.0, 112.0),
            earTiltDeg: 6.2,
            headTiltDeg: -2.2,
            armLiftDeg: 21.0,
            wagSpeed: 2.25,
            wagAmpDeg: 18.0
        )
    } else if label == "X2" || label == "x2" {
        return KuromiMoodProfile(
            key: label,
            badgeTitle: "心动全开",
            faceSprite: "kuromi_face_love",
            allowBlink: false,
            bgTop: rgba(255.0, 162.0, 204.0),
            bgMid: rgba(255.0, 192.0, 226.0),
            bgBot: rgba(238.0, 188.0, 250.0),
            accent: rgba(255.0, 66.0, 138.0),
            accentDeep: rgba(198.0, 38.0, 106.0),
            glow: rgba(255.0, 108.0, 168.0),
            earTiltDeg: 7.4,
            headTiltDeg: 2.0,
            armLiftDeg: 24.0,
            wagSpeed: 2.55,
            wagAmpDeg: 19.5
        )
    }
    return kmMoodForGearLabel("E")
}

private func kmResolveMood(ctx: DashThemeContext) -> KuromiResolvedMood {
    let gearOn = ctx.fx.gearMix > 0.15
    let speed = dMax(0.0, ctx.s.speedKmh)
    var currProfile = kmMoodForGearLabel("E")
    var prevProfile = currProfile
    var isShifting = false
    var shiftRaw = 1.0
    var shiftPulse = 0.0

    if gearOn {
        let gLab = ctx.effectiveGear.label
        currProfile = kmMoodForGearLabel(gLab)
        let prevLab = ctx.fx.previousGearLabel.isEmpty ? gLab : ctx.fx.previousGearLabel
        prevProfile = kmMoodForGearLabel(prevLab)
        let elapsed = ctx.fx.gearShiftElapsedSec
        let activeShift = (prevLab != gLab) && elapsed >= 0.0 && elapsed < 0.72
        isShifting = activeShift
        shiftRaw = activeShift ? dClamp(elapsed / 0.68, 0.0, 1.0) : 1.0
        shiftPulse = activeShift ? dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0) : 0.0
    } else {
        // Non-BLE / GPS automatic speed-driven mood progression so Kuromi stays lively without BLE!
        if speed < 1.2 {
            currProfile = kmMoodForGearLabel("A")
        } else if speed < 22.0 {
            currProfile = kmMoodForGearLabel("E")
        } else if speed < 42.0 {
            currProfile = kmMoodForGearLabel("D")
        } else if speed < 62.0 {
            currProfile = kmMoodForGearLabel("S")
        } else {
            currProfile = kmMoodForGearLabel("X2")
        }
        prevProfile = currProfile
    }

    let morph = isShifting ? smoothstep(shiftRaw) : 1.0
    var bgTop = mixColor(prevProfile.bgTop, currProfile.bgTop, morph)
    var bgMid = mixColor(prevProfile.bgMid, currProfile.bgMid, morph)
    var bgBot = mixColor(prevProfile.bgBot, currProfile.bgBot, morph)
    var accent = mixColor(prevProfile.accent, currProfile.accent, morph)
    var accentDeep = mixColor(prevProfile.accentDeep, currProfile.accentDeep, morph)
    var glow = mixColor(prevProfile.glow, currProfile.glow, morph)

    // Angry Nitro Strawberry-Pink transformation (`#F8A9BC` exact match to uploaded angry wallpaper!)
    let nitroActiveRaw = (ctx.s.nitro.isEnabled && ctx.s.nitro.isActive) ? 1.0 : 0.0
    let angryMix = dClamp(dMax(ctx.fx.nitroMix, nitroActiveRaw * 0.92), 0.0, 1.0)
    if angryMix > 0.01 {
        let angryPinkTop = rgba(246.0, 152.0, 178.0)
        let angryPinkMid = rgba(248.0, 169.0, 188.0)
        let angryPinkBot = rgba(244.0, 146.0, 174.0)
        bgTop = mixColor(bgTop, angryPinkTop, angryMix)
        bgMid = mixColor(bgMid, angryPinkMid, angryMix)
        bgBot = mixColor(bgBot, angryPinkBot, angryMix)
        accent = mixColor(accent, rgba(238.0, 56.0, 112.0), angryMix)
        accentDeep = mixColor(accentDeep, rgba(182.0, 28.0, 78.0), angryMix)
        glow = mixColor(glow, rgba(255.0, 92.0, 142.0), angryMix)
    }

    return KuromiResolvedMood(
        active: currProfile,
        isShifting: isShifting,
        shiftRaw: shiftRaw,
        shiftPulse: shiftPulse,
        angryMix: angryMix,
        bgTop: bgTop,
        bgMid: bgMid,
        bgBot: bgBot,
        accent: accent,
        accentDeep: accentDeep,
        glow: glow,
        ink: rgba(36.0, 24.0, 38.0),
        inkSoft: rgba(88.0, 62.0, 90.0),
        white: rgba(255.0, 253.0, 254.0)
    )
}

private func kmMakeThemePalette(_ mood: KuromiResolvedMood) -> DashThemePalette {
    // NavViewportWidget uses dark plum-charcoal map scrim so white road labels pop while pink accent highlights maneuvers
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(42.0, 28.0, 46.0),
        surfaceFill: rgba(255.0, 244.0, 249.0, 0.88),
        surfaceStroke: withAlpha(mood.accent, 0.50),
        trackFill: rgba(54.0, 36.0, 58.0, 0.16),
        textPrimary: mood.ink,
        textSecondary: mood.accentDeep,
        textMuted: mood.inkSoft,
        accentPrimary: mood.accent,
        accentSecondary: rgba(192.0, 132.0, 245.0),
        accentWarn: rgba(238.0, 136.0, 34.0),
        accentDanger: rgba(232.0, 44.0, 92.0),
        accentRegen: rgba(46.0, 188.0, 152.0)
    )
}

// MARK: - Full-Screen Dreamy Sanrio Kawaii Wallpaper Backdrop

private func kmDrawWallpaperBackdrop(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood
) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let fullRect = DashRect(x: 0.0, y: 0.0, width: W, height: H)
    let t = gKuromiBus.animTime
    let angry = mood.angryMix

    if canvas.hasCustomWallpaper {
        canvas.drawCustomWallpaper(rect: fullRect)
        let veilA = 0.22 + 0.18 * ctx.fx.wallpaperRideMix + 0.16 * angry
        canvas.fillLinearGradient(
            rect: fullRect,
            x1: 0.0, y1: 0.0, x2: 0.0, y2: H,
            colors: [withAlpha(mood.bgTop, veilA), withAlpha(mood.bgBot, veilA + 0.08)]
        )
    } else {
        // 1. Silky pastel strawberry-milk & lavender gradient sky
        canvas.fillLinearGradient(
            rect: fullRect,
            x1: 0.0, y1: 0.0, x2: W * 0.35, y2: H,
            colors: [mood.bgTop, mood.bgMid, mood.bgBot],
            locations: [0.0, 0.54, 1.0]
        )

        // 2. Soft diagonal candy-gingham pastel plaid ribbons (dt-integrated drift, zero jumps!)
        let stripeStep = mPx(m, 68.0)
        let stripeW = mLine(m, 16.0)
        let ginghamAlpha = (0.17 - 0.08 * angry)
        if ginghamAlpha > 0.02 {
            let drift = dRem(gKuromiBus.ginghamDrift * mPx(m, 1.0), stripeStep)
            var sx = -H + drift
            while sx < W + H {
                canvas.drawLine(
                    x1: sx, y1: 0.0,
                    x2: sx + H * 0.72, y2: H,
                    color: rgba(255.0, 255.0, 255.0, ginghamAlpha),
                    width: stripeW,
                    cap: .butt
                )
                sx += stripeStep
            }
            var sx2 = -stripeStep + (stripeStep - drift)
            while sx2 < W + H {
                canvas.drawLine(
                    x1: sx2 + H * 0.72, y1: 0.0,
                    x2: sx2, y2: H,
                    color: withAlpha(mood.accent, 0.055 * (1.0 - angry * 0.5)),
                    width: stripeW * 0.65,
                    cap: .butt
                )
                sx2 += stripeStep * 1.25
            }
        }

        // 3. Soft cotton-candy cloud puffs along the lower wallpaper horizon
        let cloudBaseY = H - mPx(m, 26.0)
        let cloudBob = dSin(kmPeriodicRad(t, 5.2)) * mPx(m, 3.0)
        let cloudAlpha = 0.42 * (1.0 - angry * 0.55)
        if cloudAlpha > 0.03 {
            let cloudCount = 9
            for i in 0..<cloudCount {
                let cx = (toDouble(i) + 0.4) * (W / toDouble(cloudCount))
                let rad = mPx(m, 56.0 + 18.0 * dSin(toDouble(i) * 1.9))
                let cy = cloudBaseY + cloudBob * (i % 2 == 0 ? 1.0 : -0.7)
                canvas.fillCircle(cx: cx, cy: cy, radius: rad, color: rgba(255.0, 255.0, 255.0, cloudAlpha))
            }
        }
    }

    // 4. Delicate Sanrio white scallop lace ribbon along top & bottom screen edges
    let laceR = mPx(m, 13.5)
    let laceStep = laceR * 1.65
    let laceAlpha = 0.48 - 0.16 * angry
    var lx = laceR * 0.5
    var laceIdx = 0
    while lx < W + laceR {
        canvas.fillCircle(cx: lx, cy: mPx(m, 2.0), radius: laceR, color: rgba(255.0, 255.0, 255.0, laceAlpha))
        canvas.fillCircle(cx: lx, cy: H - mPx(m, 2.0), radius: laceR, color: rgba(255.0, 255.0, 255.0, laceAlpha))
        if laceIdx % 3 == 0 {
            canvas.fillCircle(cx: lx, cy: mPx(m, 7.5), radius: mPx(m, 2.1), color: withAlpha(mood.accent, 0.45))
        }
        lx += laceStep
        laceIdx += 1
    }

    // 5. Drifting Wallpaper Polka-Hearts, Mini Skulls & Sparkles (strictly dt-integrated `heartTravel` — zero speed-change teleport!)
    let spanH = H + mPx(m, 56.0)
    let travel = gKuromiBus.heartTravel * mPx(m, 1.0)
    for i in 0..<14 {
        let seedX = hashUnit(i, 19)
        let seedY = hashUnit(i, 43)
        let rate = 0.68 + 0.64 * hashUnit(i, 71)
        let yProg = dRem(seedY * spanH + travel * rate, spanH)
        let py = H + mPx(m, 28.0) - yProg
        let sway = dSin(t * (0.9 + 0.45 * rate) + seedX * 9.0) * mPx(m, 12.0)
        let px = mPx(m, 24.0) + seedX * (W - mPx(m, 48.0)) + sway
        let edgeFade = dClamp(py / mPx(m, 40.0), 0.0, 1.0) * dClamp((H + mPx(m, 16.0) - py) / mPx(m, 42.0), 0.0, 1.0)
        if edgeFade < 0.04 {
            continue
        }

        if angry > 0.45 && (i % 3 == 0) {
            let pop = 0.88 + 0.16 * dSin(t * 5.0 + toDouble(i))
            kmDrawAngerVein(
                canvas: canvas,
                cx: px,
                cy: py,
                radius: mPx(m, 11.5 * pop),
                rotDeg: 14.0 + toDouble(i * 17),
                color: rgba(255.0, 255.0, 255.0, 0.75 * edgeFade * angry),
                outline: withAlpha(mood.accentDeep, 0.28 * edgeFade * angry),
                lineWidth: mLine(m, 2.4)
            )
        } else if i % 4 == 0 {
            let hr = mPx(m, 6.2 + 3.4 * hashUnit(i, 89))
            kmDrawHeart(
                canvas: canvas,
                cx: px,
                cy: py,
                size: hr,
                fill: withAlpha(i % 8 == 0 ? mood.white : mood.accent, (0.34 + 0.18 * angry) * edgeFade)
            )
        } else if i % 4 == 1 {
            let sr = mPx(m, 7.5 + 3.0 * hashUnit(i, 101))
            kmDrawMiniSkull(
                canvas: canvas,
                cx: px,
                cy: py,
                r: sr,
                fill: withAlpha(rgba(247.0, 146.0, 182.0), 0.36 * edgeFade),
                eyeColor: withAlpha(mood.ink, 0.32 * edgeFade)
            )
        } else {
            let tw = 0.55 + 0.45 * dSin(t * 2.4 + toDouble(i) * 1.7)
            let kr = mPx(m, 5.5 + 4.0 * tw)
            kmDrawSparkle4(
                canvas: canvas,
                cx: px,
                cy: py,
                rx: kr,
                ry: kr * 1.2,
                color: rgba(255.0, 255.0, 255.0, 0.62 * edgeFade * tw)
            )
        }
    }

    // 6. Gear-Shift Expanding Kawaii Heart-Ribbon Shockwave Ring!
    if mood.isShifting && mood.shiftRaw < 0.96 {
        let prog = mood.shiftRaw
        let burstCx = dLerp(W * 0.54, W * 0.66, ctx.fx.navMix)
        let burstCy = H * 0.50
        let ringR = mPx(m, 58.0 + 195.0 * prog)
        let ringA = (1.0 - prog) * (1.0 - prog) * 0.65
        canvas.drawArc(
            cx: burstCx,
            cy: burstCy,
            radius: ringR,
            startDeg: 0.0,
            endDeg: 360.0,
            color: withAlpha(mood.white, ringA),
            lineWidth: mLine(m, 5.0 * (1.0 - prog * 0.5)),
            cap: .round
        )
        for k in 0..<8 {
            let ang = toDouble(k) * (DASH_PI * 0.25) + prog * 0.8
            let hx = burstCx + dCos(ang) * ringR
            let hy = burstCy + dSin(ang) * ringR
            kmDrawHeart(
                canvas: canvas,
                cx: hx,
                cy: hy,
                size: mPx(m, 8.5 * (1.0 - prog * 0.4)),
                fill: withAlpha(k % 2 == 0 ? mood.accent : mood.white, ringA * 1.2)
            )
        }
    }
}

// MARK: - Floating Wallpaper Companion Stickers (Baku, Heart Wand, Cupcake, Kuromi Logo)

private func kmDrawWallpaperCompanions(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    kuromiCx: Double,
    kuromiCy: Double,
    kuromiScale: Double
) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let t = gKuromiBus.animTime
    let navMix = ctx.fx.navMix
    let angry = mood.angryMix

    // 1) Flying Chibi Baku sidekick bobbing gently beside Kuromi (glides above her in Nav mode so map never clips him!)
    let bakuBob = dSin(kmPeriodicRad(t, 2.6)) * mPx(m, 6.5)
    let bakuRot = dSin(kmPeriodicRad(t, 3.4)) * 5.5 + angry * dSin(t * 9.5) * 4.5
    let bakuOffX = dLerp(-mPx(m, 148.0), mPx(m, 54.0), navMix) * kuromiScale
    let bakuOffY = dLerp(-mPx(m, 88.0), -mPx(m, 158.0), navMix) * kuromiScale
    let bakuX = kuromiCx + bakuOffX
    let bakuY = kuromiCy + bakuOffY + bakuBob
    let bakuSize = mPx(m, 76.0) * (0.96 - 0.14 * navMix)
    canvas.drawImage(
        name: "kuromi_baku",
        cx: bakuX,
        cy: bakuY,
        width: bakuSize,
        height: bakuSize,
        anchorX: 0.5,
        anchorY: 0.5,
        rotationDeg: bakuRot,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: 0.95,
        additive: false
    )

    // 2) Magical Pink Heart Wand & Strawberry Cupcake sticker decals (fade cleanly when Navigation opens)
    let stickerAlpha = (1.0 - navMix) * (1.0 - angry * 0.35)
    if stickerAlpha > 0.04 {
        let wandBob = dSin(kmPeriodicRad(t + 0.9, 3.2)) * mPx(m, 5.0)
        let wandX = kuromiCx + mPx(m, 134.0) * kuromiScale
        let wandY = kuromiCy + mPx(m, 16.0) * kuromiScale + wandBob
        let wandSz = mPx(m, 66.0)
        canvas.drawImage(
            name: "kuromi_charm_wand",
            cx: wandX,
            cy: wandY,
            width: wandSz,
            height: wandSz,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: dSin(kmPeriodicRad(t, 4.0)) * 7.5,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: 0.92 * stickerAlpha,
            additive: false
        )

        let cakeBob = dSin(kmPeriodicRad(t + 1.8, 3.8)) * mPx(m, 4.5)
        let hasTopRightBox = ctx.screen.floatingAnchor == .topRight
        let cakeX = hasTopRightBox ? (W - mPx(m, 72.0)) : (W - mPx(m, 88.0))
        let cakeY = hasTopRightBox ? (H - mPx(m, 108.0) + cakeBob) : (mPx(m, 104.0) + cakeBob)
        let cakeSz = mPx(m, 60.0)
        canvas.drawImage(
            name: "kuromi_charm_cake",
            cx: cakeX,
            cy: cakeY,
            width: cakeSz,
            height: cakeSz,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: -6.0 + dSin(kmPeriodicRad(t, 3.5)) * 5.0,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: 0.90 * stickerAlpha,
            additive: false
        )
    }

    // 3) Iconic Chunky Pink Bubble `Kuromi ↗` Devil-Tail Wallpaper Logo!
    let logoAlpha = dClamp(1.0 - navMix * 1.25, 0.0, 1.0)
    if logoAlpha > 0.03 {
        let hasTopRightBox = ctx.screen.floatingAnchor == .topRight
        let angryBounce = angry * (0.5 - 0.5 * dCos(t * 10.5)) * mPx(m, 5.0)
        let logoW = mPx(m, hasTopRightBox ? 164.0 : 184.0) * (1.0 + 0.04 * angry)
        let logoH = logoW * (116.0 / 360.0)
        let logoX = hasTopRightBox ? (kuromiCx + mPx(m, 4.0)) : kuromiCx
        let logoY = kuromiCy + mPx(m, 146.0) * kuromiScale - angryBounce
        canvas.drawImage(
            name: "kuromi_logo",
            cx: logoX,
            cy: logoY,
            width: logoW,
            height: logoH,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: angry * dSin(t * 10.5) * 1.2,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: logoAlpha,
            additive: false
        )
    }
}

// MARK: - Multi-Part Live2D Rigged Kuromi Character

private func kmSelectFaceSprite(
    mood: KuromiResolvedMood,
    now: Double
) -> String {
    if mood.angryMix >= 0.38 {
        return "kuromi_face_angry"
    }
    if mood.isShifting && mood.shiftRaw < 0.34 {
        return "kuromi_face_shift"
    }
    if !mood.active.allowBlink {
        return mood.active.faceSprite
    }
    // Natural organic Live2D blink cycle every 4.5s (with occasional cute double-blink)
    let period = 4.5
    let cycleIdx = floorInt(now / period)
    let phase = now - toDouble(cycleIdx) * period
    let offset = 1.15 + hashUnit(cycleIdx, 67) * 1.7
    let t = phase - offset
    if t >= 0.0 && t < 0.055 {
        return "kuromi_face_half"
    } else if t >= 0.055 && t < 0.145 {
        return "kuromi_face_closed"
    } else if t >= 0.145 && t < 0.20 {
        return "kuromi_face_half"
    }
    if hashUnit(cycleIdx, 97) > 0.80 {
        let t2 = t - 0.33
        if t2 >= 0.0 && t2 < 0.05 {
            return "kuromi_face_half"
        } else if t2 >= 0.05 && t2 < 0.12 {
            return "kuromi_face_closed"
        } else if t2 >= 0.12 && t2 < 0.17 {
            return "kuromi_face_half"
        }
    }
    return mood.active.faceSprite
}

private func kmDrawLive2DCharacter(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    stageCx: Double,
    stageCy: Double,
    charScale: Double
) {
    let m = ctx.metrics
    let t = gKuromiBus.animTime
    let speedFrac = ctx.fx.speedFrac
    let angry = mood.angryMix

    // Base rig dimensions (`440 x 496` shared coordinate sheet)
    let sc = mPx(m, 0.66) * charScale
    let rigW = 440.0 * sc
    let rigH = 496.0 * sc
    let faceW = 300.0 * sc
    let faceH = 280.0 * sc

    // Smooth continuous Live2D breathing, speed wind, gear-shift hop & cushioned C-infinity angry Nitro bounce!
    let breath = dSin(kmPeriodicRad(t, 2.8))
    let delayed = dSin(kmPeriodicRad(t - 0.38, 2.8))
    let sway = dSin(kmPeriodicRad(t, 4.2))

    let shiftHop = mood.isShifting
        ? (-mPx(m, 15.0) * dSin(mood.shiftRaw * DASH_PI) * (1.0 - mood.shiftRaw * 0.25))
        : 0.0
    let shiftSquash = mood.isShifting
        ? (0.048 * dSin(mood.shiftRaw * DASH_PI * 2.0) * (1.0 - mood.shiftRaw))
        : 0.0

    // Cushioned C-infinity angry bounce (~1.7 Hz, zero high-frequency jitter!)
    let angryStomp = (0.5 - 0.5 * dCos(t * 10.5)) * angry
    let angryWiggle = dSin(t * 10.5) * angry

    // Soft glowing pastel aura behind Kuromi
    let haloR = mPx(m, 138.0 + 26.0 * angry) * charScale
    canvas.drawRadialGlow(
        cx: stageCx,
        cy: stageCy - mPx(m, 12.0) * charScale,
        radius: haloR,
        innerColor: withAlpha(angry > 0.35 ? mood.white : mood.glow, 0.44 + 0.18 * angry),
        outerColor: rgba(255.0, 255.0, 255.0, 0.0)
    )

    // Soft oval plush ground shadow beneath her petite bunny feet
    let shadowY = stageCy + rigH * 0.255
    let shadowRx = rigW * (0.21 - 0.025 * angryStomp)
    canvas.drawRadialGlow(
        cx: stageCx,
        cy: shadowY,
        radius: shadowRx,
        innerColor: withAlpha(mood.accentDeep, 0.22),
        outerColor: withAlpha(mood.accentDeep, 0.0)
    )

    // Normalized joint pivots matching `build_kuromi_assets.py`
    let axWaist = 0.50
    let ayWaist = 397.5 / 496.0
    let axTail = 172.0 / 440.0
    let ayTail = 397.5 / 496.0
    let axArmL = 158.5 / 440.0
    let axArmR = 281.5 / 440.0
    let ayArm = 345.0 / 496.0
    let axNeck = 0.50
    let ayNeck = 324.0 / 496.0
    let axEarL = 142.0 / 440.0
    let axEarR = 298.0 / 440.0
    let ayEar = 162.0 / 496.0
    let axBow = 142.0 / 440.0
    let ayBow = 142.5 / 496.0
    let axFace = 0.50
    let ayFace = 232.0 / 496.0
    let axAnger = 301.0 / 440.0
    let ayAnger = 195.0 / 496.0

    // Root body transform (anchored at waist)
    let bodyCx = stageCx + angryWiggle * mPx(m, 1.6) - ctx.fx.rollOffset * mPx(m, 4.0)
    let bodyCy = stageCy + (ayWaist - 0.52) * rigH - breath * mPx(m, 2.0) + shiftHop - angryStomp * mPx(m, 7.5)
    let bodySx = 1.0 - 0.011 * breath - shiftSquash + 0.020 * angryStomp
    let bodySy = 1.0 + 0.015 * breath + shiftSquash - 0.016 * angryStomp
    let bodyRot = sway * (0.9 + 1.1 * speedFrac) * (1.0 - 0.5 * angry) + angryWiggle * 1.4 - ctx.fx.rollOffset * 2.0

    // 1. Articulated Devil Tail (strictly dt-integrated `tailPhase` — silky continuous wag across gear shifts!)
    let tailPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axTail, ayTail, rigW, rigH)
    let wagAmp = dLerp(mood.active.wagAmpDeg, 18.0, angry)
    let tailRot = bodyRot + dSin(gKuromiBus.tailPhase) * wagAmp
    let tailAlpha = dClamp(1.0 - angry * 1.45, 0.0, 1.0)
    if tailAlpha > 0.02 {
        canvas.drawImage(
            name: "kuromi_tail",
            cx: tailPt.x,
            cy: tailPt.y,
            width: rigW,
            height: rigH,
            anchorX: axTail,
            anchorY: ayTail,
            rotationDeg: tailRot,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: tailAlpha,
            additive: false
        )
    }

    // 2. Chibi Marshmallow Body + Jester Collar
    canvas.drawImage(
        name: "kuromi_body",
        cx: bodyCx,
        cy: bodyCy,
        width: rigW,
        height: rigH,
        anchorX: axWaist,
        anchorY: ayWaist,
        rotationDeg: bodyRot,
        scaleX: bodySx,
        scaleY: bodySy,
        alpha: 1.0,
        additive: false
    )

    // 3. Articulated Cute Paws (normal gears) <-> Clenched Shaking Angry Fists (Nitro!)
    let armLPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axArmL, ayArm, rigW, rigH)
    let armRPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axArmR, ayArm, rigW, rigH)

    if angry < 0.96 {
        let waveWave = dSin(kmPeriodicRad(t, 2.2)) * (3.2 + 3.5 * speedFrac)
        let shiftFlap = mood.isShifting ? (18.0 * dSin(mood.shiftRaw * DASH_PI)) : 0.0
        let lift = gKuromiBus.armLiftSmooth + shiftFlap
        let armAlpha = dClamp(1.0 - angry * 1.3, 0.0, 1.0)
        if armAlpha > 0.02 {
            canvas.drawImage(
                name: "kuromi_arm_l",
                cx: armLPt.x,
                cy: armLPt.y,
                width: rigW,
                height: rigH,
                anchorX: axArmL,
                anchorY: ayArm,
                rotationDeg: bodyRot + lift + waveWave,
                scaleX: bodySx,
                scaleY: bodySy,
                alpha: armAlpha,
                additive: false
            )
            canvas.drawImage(
                name: "kuromi_arm_r",
                cx: armRPt.x,
                cy: armRPt.y,
                width: rigW,
                height: rigH,
                anchorX: axArmR,
                anchorY: ayArm,
                rotationDeg: bodyRot - lift - waveWave * 0.85,
                scaleX: bodySx,
                scaleY: bodySy,
                alpha: armAlpha,
                additive: false
            )
        }
    }

    if angry > 0.04 {
        let fistAlpha = dClamp(angry * 1.35, 0.0, 1.0)
        let pumpL = dSin(t * 11.5) * 5.2 * angry
        let pumpR = -dSin(t * 11.5 + 0.4) * 5.2 * angry
        canvas.drawImage(
            name: "kuromi_fist_l",
            cx: armLPt.x,
            cy: armLPt.y,
            width: rigW,
            height: rigH,
            anchorX: axArmL,
            anchorY: ayArm,
            rotationDeg: bodyRot + pumpL,
            scaleX: bodySx,
            scaleY: bodySy,
            alpha: fistAlpha,
            additive: false
        )
        canvas.drawImage(
            name: "kuromi_fist_r",
            cx: armRPt.x,
            cy: armRPt.y,
            width: rigW,
            height: rigH,
            anchorX: axArmR,
            anchorY: ayArm,
            rotationDeg: bodyRot + pumpR,
            scaleX: bodySx,
            scaleY: bodySy,
            alpha: fistAlpha,
            additive: false
        )
    }

    // 4. Exact Neck Joint -> Head / Hood Kinematics (0.0px chin detachment!)
    let neckPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axNeck, ayNeck, rigW, rigH)
    let calmHeadTilt = gKuromiBus.headTiltSmooth + delayed * 1.3 + sway * 0.9
    let shiftHeadNod = mood.isShifting ? (-4.0 * dSin(mood.shiftRaw * DASH_PI)) : 0.0
    let headRot = bodyRot + calmHeadTilt * (1.0 - angry) + shiftHeadNod + angryWiggle * 1.6

    // 5. Independent Left & Right Pointed Jester Ears (strictly dt-integrated `earPhase` — zero speed-change jitter!)
    let earLPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axEarL, ayEar, rigW, rigH)
    let earRPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axEarR, ayEar, rigW, rigH)
    let earFlutter = dSin(gKuromiBus.earPhase) * (1.0 + 1.4 * speedFrac + 1.4 * angry)
    let shiftPerk = mood.isShifting ? (7.5 * dSin(mood.shiftRaw * DASH_PI)) : 0.0
    let earBase = gKuromiBus.earTiltSmooth * (1.0 - angry) + shiftPerk + angry * 3.2

    canvas.drawImage(
        name: "kuromi_ear_l",
        cx: earLPt.x,
        cy: earLPt.y,
        width: rigW,
        height: rigH,
        anchorX: axEarL,
        anchorY: ayEar,
        rotationDeg: headRot + earBase + earFlutter,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: 1.0,
        additive: false
    )
    canvas.drawImage(
        name: "kuromi_ear_r",
        cx: earRPt.x,
        cy: earRPt.y,
        width: rigW,
        height: rigH,
        anchorX: axEarR,
        anchorY: ayEar,
        rotationDeg: headRot - earBase - earFlutter * 0.9,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: 1.0,
        additive: false
    )

    // 6. Black Jester Hood + Marshmallow Widow's Peak Face
    canvas.drawImage(
        name: "kuromi_hood",
        cx: neckPt.x,
        cy: neckPt.y,
        width: rigW,
        height: rigH,
        anchorX: axNeck,
        anchorY: ayNeck,
        rotationDeg: headRot,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: 1.0,
        additive: false
    )

    // 7. Dynamic Gear-Driven Facial Expression + Synchronized Forehead Pink Skull!
    let facePt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axFace, ayFace, rigW, rigH)
    let faceSprite = kmSelectFaceSprite(mood: mood, now: t)
    canvas.drawImage(
        name: faceSprite,
        cx: facePt.x,
        cy: facePt.y,
        width: faceW,
        height: faceH,
        anchorX: 0.5,
        anchorY: 0.5,
        rotationDeg: headRot,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: 1.0,
        additive: false
    )

    // 8. Candy-Striped Girly Ribbon Bow on Left Ear (fades cleanly during Angry Nitro to reveal pure angry hood!)
    if angry < 0.95 {
        let bowPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axBow, ayBow, rigW, rigH)
        let bowFlutter = dSin(kmPeriodicRad(t, 2.5)) * 2.0 + shiftPerk * 0.4
        canvas.drawImage(
            name: "kuromi_bow",
            cx: bowPt.x,
            cy: bowPt.y,
            width: rigW,
            height: rigH,
            anchorX: axBow,
            anchorY: ayBow,
            rotationDeg: headRot + bowFlutter,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: dClamp(1.0 - angry * 1.4, 0.0, 1.0),
            additive: false
        )
    }

    // 9. Pulsing White Comic Anger Vein Mark (`💢`) on Kuromi's Hood during Nitro!
    if angry > 0.05 {
        let angerPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axAnger, ayAnger, rigW, rigH)
        let throb = 0.94 + 0.16 * (0.5 + 0.5 * dSin(t * 7.5))
        let markSz = 82.0 * sc * throb
        canvas.drawImage(
            name: "kuromi_anger_mark",
            cx: angerPt.x,
            cy: angerPt.y,
            width: markSz,
            height: markSz,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: headRot + dSin(t * 7.5) * 3.0,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: dClamp(angry * 1.3, 0.0, 1.0),
            additive: false
        )
    }

    // 10. Cute Sleepy Floating `z Z ♡` Bubbles when in Sleepy `P/A` mood!
    if mood.active.key == "A" && angry < 0.2 && !mood.isShifting {
        for b in 0..<3 {
            let cyc = dRem(t * 0.45 + toDouble(b) * 0.33, 1.0)
            let bx = neckPt.x + mPx(m, 52.0 + 26.0 * cyc) * charScale + dSin(cyc * 5.0) * mPx(m, 5.0)
            let by = neckPt.y - mPx(m, 56.0 + 54.0 * cyc) * charScale
            let ba = dSin(cyc * DASH_PI) * 0.85
            let txt = b == 2 ? "♡" : (b == 1 ? "Z" : "z")
            kmDrawStickerText(
                canvas: canvas,
                text: txt,
                x: bx,
                y: by,
                size: mSp(m, 14.0 + toDouble(b) * 4.0),
                weight: .heavy,
                fill: withAlpha(mood.white, ba),
                stroke: withAlpha(mood.ink, ba * 0.85),
                strokePct: 14.0,
                align: .center
            )
        }
    }
}

// MARK: - Kawaii Sticker Speedometer, Complete Gear Ladder & Candy Load Ribbon

private func kmDrawGearMoodHeader(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    cx: Double,
    topY: Double
) {
    let m = ctx.metrics
    let angry = mood.angryMix
    let gearOn = ctx.fx.gearMix > 0.08
    let activeLab = ctx.effectiveGear.label

    // 1. Cute Ribbon Mood Pill Tag (vector rounded tag + heart/anger emblem)
    let pillW = mPx(m, angry > 0.4 ? 174.0 : 158.0)
    let pillH = mPx(m, 30.0)
    let pillRect = DashRect(x: cx - pillW * 0.5, y: topY, width: pillW, height: pillH)
    let popScale = 1.0 + 0.08 * mood.shiftPulse
    let scaledW = pillW * popScale
    let scaledH = pillH * popScale
    let scaledRect = DashRect(x: cx - scaledW * 0.5, y: topY - (scaledH - pillH) * 0.5, width: scaledW, height: scaledH)

    kmFillRoundedShape(
        canvas: canvas,
        rect: scaledRect,
        radius: scaledH * 0.5,
        fill: angry > 0.45 ? mood.ink : rgba(255.0, 255.0, 255.0, 0.86),
        stroke: angry > 0.45 ? mood.white : mood.accent,
        lineWidth: mLine(m, 2.2)
    )

    let badgeTxt: String
    if angry > 0.45 {
        badgeTxt = "生气氮气冲刺!"
    } else if gearOn && !activeLab.isEmpty {
        badgeTxt = "\(activeLab) · \(mood.active.badgeTitle)"
    } else {
        badgeTxt = mood.active.badgeTitle
    }

    // Little left ornament inside mood tag
    let iconX = scaledRect.minX + mPx(m, 17.0)
    let iconY = scaledRect.midY
    if angry > 0.45 {
        kmDrawAngerVein(
            canvas: canvas,
            cx: iconX,
            cy: iconY,
            radius: mPx(m, 7.2),
            rotDeg: 15.0,
            color: mood.accent,
            outline: nil,
            lineWidth: mLine(m, 2.0)
        )
    } else {
        kmDrawHeart(
            canvas: canvas,
            cx: iconX,
            cy: iconY,
            size: mPx(m, 6.8),
            fill: mood.accent
        )
    }

    canvas.drawText(
        text: badgeTxt,
        x: cx + mPx(m, 7.0),
        y: scaledRect.midY,
        size: mSp(m, 14.5),
        weight: .heavy,
        color: angry > 0.45 ? mood.white : mood.ink,
        align: .center,
        monoDigits: false
    )

    // 2. Complete Standard Ninebot / Dz110P Mk2 Gear Charm Ladder (Spec §3.2: 0px hidden when no real gear data!)
    if gearOn {
        let prevLbl = ctx.fx.previousGearLabel
        let isDz110PMk2 = activeLab == "C" || activeLab == "F" || activeLab == "x1" || activeLab == "x2"
            || prevLbl == "C" || prevLbl == "F" || prevLbl == "x1" || prevLbl == "x2"
        var ladder: [String] = isDz110PMk2 ? ["A", "E", "C", "F", "x1", "x2"] : ["A", "E", "D", "S", "X1", "X2"]
        if activeLab == "4" {
            ladder = isDz110PMk2 ? ["A", "E", "C", "F", "4", "x1", "x2"] : ["A", "E", "D", "S", "4", "X1", "X2"]
        }

        let count = ladder.count
        let stepX = mPx(m, count > 6 ? 27.0 : 30.5)
        let startX = cx - toDouble(count - 1) * stepX * 0.5
        let railY = topY + pillH + mPx(m, 16.5)
        let alphaG = dClamp(ctx.fx.gearMix, 0.0, 1.0)

        for i in 0..<count {
            let gItem = ladder[i]
            let gx = startX + toDouble(i) * stepX
            let isSel = (gItem == activeLab)
            if isSel {
                let chipR = mPx(m, 11.5 + 2.0 * mood.shiftPulse)
                canvas.fillCircle(cx: gx, cy: railY, radius: chipR, color: withAlpha(mood.ink, 0.92 * alphaG))
                canvas.drawArc(
                    cx: gx, cy: railY, radius: chipR,
                    startDeg: 0.0, endDeg: 360.0,
                    color: withAlpha(mood.accent, alphaG),
                    lineWidth: mLine(m, 2.0),
                    cap: .round
                )
                canvas.drawText(
                    text: gItem,
                    x: gx,
                    y: railY,
                    size: mSp(m, 11.8),
                    weight: .heavy,
                    color: withAlpha(mood.white, alphaG),
                    align: .center,
                    monoDigits: true
                )
            } else {
                canvas.fillCircle(cx: gx, cy: railY, radius: mPx(m, 8.8), color: rgba(255.0, 255.0, 255.0, 0.58 * alphaG))
                canvas.drawText(
                    text: gItem,
                    x: gx,
                    y: railY,
                    size: mSp(m, 11.0),
                    weight: .bold,
                    color: withAlpha(mood.inkSoft, 0.78 * alphaG),
                    align: .center,
                    monoDigits: true
                )
            }
        }
    }
}

private func kmDrawCandySpeedCluster(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    cx: Double,
    cy: Double,
    compact: Bool
) {
    let m = ctx.metrics
    let angry = mood.angryMix
    let speedText = dashboardSpeedText(ctx.s)
    let maxScale = dMax(25.0, ctx.s.maxScaleKmh)
    let speedFrac = dClamp(ctx.s.speedKmh / maxScale, 0.0, 1.0)

    // Soft marshmallow glow pillow behind speed digits for effortless 0.2s outdoor glance legibility
    let ringR = mPx(m, compact ? 64.0 : 98.0)
    canvas.drawRadialGlow(
        cx: cx,
        cy: cy,
        radius: ringR * 1.18,
        innerColor: rgba(255.0, 255.0, 255.0, 0.64 - 0.14 * angry),
        outerColor: rgba(255.0, 255.0, 255.0, 0.0)
    )

    // Delicate Sakura Candy Speed Arc (`145° -> 395°`, 250° sweep) with gliding Heart Tip!
    let startDeg = 145.0
    let sweepDeg = 250.0
    let trackW = mLine(m, compact ? 6.8 : 9.6)

    canvas.drawArc(
        cx: cx,
        cy: cy,
        radius: ringR,
        startDeg: startDeg,
        endDeg: startDeg + sweepDeg,
        color: rgba(255.0, 255.0, 255.0, 0.68),
        lineWidth: trackW + mLine(m, 3.4),
        cap: .round
    )
    canvas.drawArc(
        cx: cx,
        cy: cy,
        radius: ringR,
        startDeg: startDeg,
        endDeg: startDeg + sweepDeg,
        color: withAlpha(mood.ink, 0.12),
        lineWidth: trackW,
        cap: .round
    )

    if speedFrac > 0.008 {
        let activeEnd = startDeg + sweepDeg * speedFrac
        canvas.drawArc(
            cx: cx,
            cy: cy,
            radius: ringR,
            startDeg: startDeg,
            endDeg: activeEnd,
            color: angry > 0.45 ? mood.ink : mood.accent,
            lineWidth: trackW,
            cap: .round
        )
        // Cute gliding heart cursor at the tip of the speed arc!
        let tipRad = activeEnd * DASH_PI / 180.0
        let tipX = cx + dCos(tipRad) * ringR
        let tipY = cy + dSin(tipRad) * ringR
        kmDrawHeart(
            canvas: canvas,
            cx: tipX,
            cy: tipY,
            size: mPx(m, compact ? 6.6 : 9.2),
            fill: angry > 0.45 ? mood.accent : mood.white,
            stroke: mood.ink,
            lineWidth: mLine(m, 2.0)
        )
    }

    // Hero Plush Sticker Speed Digits (`drawText` `y` is vertical cap-height center!)
    let digitCount = strLen(speedText)
    let basePt = compact ? (digitCount >= 3 ? 62.0 : 74.0) : (digitCount >= 3 ? 98.0 : 116.0)
    let speedPt = mSp(m, basePt)
    let speedY = cy - mPx(m, compact ? 6.0 : 8.0)

    kmDrawStickerText(
        canvas: canvas,
        text: speedText,
        x: cx,
        y: speedY,
        size: speedPt,
        weight: .heavy,
        fill: mood.white,
        stroke: mood.ink,
        strokePct: 12.5,
        align: .center,
        monoDigits: true,
        glow: withAlpha(mood.accent, 0.45)
    )

    // Cute `km/h` subtitle cleanly below digits inside the lower arc opening
    kmDrawStickerText(
        canvas: canvas,
        text: "km/h",
        x: cx,
        y: cy + ringR * 0.72,
        size: mSp(m, compact ? 12.5 : 15.0),
        weight: .heavy,
        fill: mood.ink,
        stroke: mood.white,
        strokePct: 16.0,
        align: .center
    )
}

// Shared Power `W` <-> Longitudinal `±G` Candy Ribbon Meter (Spec §4.2 single shared component!)
private func kmDrawSharedCandyLoadBar(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    cx: Double,
    y: Double,
    width: Double
) {
    let m = ctx.metrics
    let barH = mPx(m, 10.5)
    let barRect = DashRect(x: cx - width * 0.5, y: y, width: width, height: barH)

    // Candy marshmallow track
    kmFillRoundedShape(
        canvas: canvas,
        rect: barRect,
        radius: barH * 0.5,
        fill: rgba(255.0, 255.0, 255.0, 0.72),
        stroke: withAlpha(mood.ink, 0.22),
        lineWidth: mLine(m, 1.6)
    )

    let hasPower = ctx.signals.hasPower || ctx.fx.powerMix > 0.35
    var posFrac = 0.0
    var negFrac = 0.0
    var readoutText = "0 W"
    var isRegen = false

    if hasPower {
        let watts = roundInt(ctx.s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts)
        posFrac = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
        negFrac = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
        isRegen = watts < -15
        readoutText = "\(watts) W"
    } else {
        let g = ctx.s.longitudinalG
        posFrac = g > 0.0 ? dClamp(g / 0.45, 0.0, 1.0) : 0.0
        negFrac = g < 0.0 ? dClamp(-g / 0.45, 0.0, 1.0) : 0.0
        isRegen = g < -0.03
        readoutText = "\(fmtSigned2(g)) G"
    }

    let halfW = width * 0.5 - mPx(m, 2.0)
    if posFrac > 0.01 {
        let fw = dMax(barH, halfW * posFrac)
        kmFillRoundedShape(
            canvas: canvas,
            rect: DashRect(x: cx, y: y + 1.0, width: dMin(halfW, fw), height: barH - 2.0),
            radius: (barH - 2.0) * 0.5,
            fill: mood.angryMix > 0.45 ? mood.ink : mood.accent
        )
    } else if negFrac > 0.01 {
        let fw = dMax(barH, halfW * negFrac)
        let rw = dMin(halfW, fw)
        kmFillRoundedShape(
            canvas: canvas,
            rect: DashRect(x: cx - rw, y: y + 1.0, width: rw, height: barH - 2.0),
            radius: (barH - 2.0) * 0.5,
            fill: rgba(58.0, 204.0, 168.0)
        )
    }

    // Center cute heart zero-divider
    kmDrawHeart(
        canvas: canvas,
        cx: cx,
        cy: y + barH * 0.5,
        size: mPx(m, 6.2),
        fill: isRegen ? rgba(58.0, 204.0, 168.0) : mood.accent,
        stroke: mood.white,
        lineWidth: mLine(m, 1.8)
    )

    // Crisp integer Watts / ±G readout below candy bar (`y` is vertical cap center)
    let valCol = isRegen ? rgba(24.0, 138.0, 110.0) : mood.ink
    kmDrawStickerText(
        canvas: canvas,
        text: readoutText,
        x: cx,
        y: y + barH + mPx(m, 14.5),
        size: mSp(m, 19.5),
        weight: .heavy,
        fill: valCol,
        stroke: mood.white,
        strokePct: 15.0,
        align: .center,
        monoDigits: true
    )
}

// MARK: - Airy Frameless Bottom Wallpaper Ribbon Dock (Clock, Battery+Voltage, Trip/Range, Priority TPMS)

private func kmDrawBottomDock(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    mood: KuromiResolvedMood
) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics

    let edgeMargin = m.isCompactScreen ? 12.0 : 22.0
    let leftPad = dMax(mPx(m, edgeMargin), ctx.screen.leftInset + mPx(m, 12.0))
    let rightPad = dMax(mPx(m, edgeMargin), ctx.screen.rightInset + mPx(m, 12.0))
    let dockY = H - dMax(mPx(m, 21.0), ctx.screen.bottomInset + mPx(m, 14.0))

    // Soft translucent marshmallow ribbon wash across the bottom 44px so numbers pop effortlessly
    let washH = mPx(m, 44.0)
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: H - washH, width: W, height: washH),
        x1: 0.0, y1: H - washH, x2: 0.0, y2: H,
        colors: [rgba(255.0, 255.0, 255.0, 0.0), rgba(255.0, 248.0, 252.0, 0.68)]
    )

    // 1. Left: Clock (`HH:mm`, Spec §3.2 recommended required item) + Trip Distance (`displayedTripDistanceKm`)
    let clockPt = mSp(m, 19.5)
    let clockTxt = snapshotClockText(ctx.s)
    kmDrawStickerText(
        canvas: canvas,
        text: clockTxt,
        x: leftPad,
        y: dockY,
        size: clockPt,
        weight: .heavy,
        fill: mood.ink,
        stroke: mood.white,
        strokePct: 9.0,
        align: .left,
        monoDigits: true
    )

    let gapHeart = clockPt * 0.68
    var cursorX = leftPad + clockPt * (toDouble(strLen(clockTxt)) * 0.64 + 0.55)
    kmDrawHeart(canvas: canvas, cx: cursorX, cy: dockY, size: mPx(m, 4.6), fill: mood.accent)
    cursorX += gapHeart

    let tripPt = mSp(m, 18.5)
    let tripKm = dMax(0.0, ctx.s.displayedTripDistanceKm)
    let tripTxt = "\(fmt1(tripKm)) km"
    kmDrawStickerText(
        canvas: canvas,
        text: tripTxt,
        x: cursorX,
        y: dockY,
        size: tripPt,
        weight: .heavy,
        fill: mood.ink,
        stroke: mood.white,
        strokePct: 9.0,
        align: .left,
        monoDigits: true
    )
    cursorX += tripPt * (toDouble(strLen(tripTxt)) * 0.58 + 0.55)

    // 2. Vehicle Battery SOC% + Real-Time Voltage (only when true vehicle battery data exists!)
    if ctx.battery.hasData {
        kmDrawHeart(canvas: canvas, cx: cursorX, cy: dockY, size: mPx(m, 4.6), fill: mood.accent)
        cursorX += gapHeart

        let pctVal = ctx.battery.percent
        let isLow = pctVal != nil && (pctVal ?? 100) <= 20
        let batFill = isLow ? rgba(232.0, 44.0, 88.0) : mood.ink
        var batStr = ctx.battery.percentText
        if let vTxt = ctx.battery.voltageText, !vTxt.isEmpty {
            if batStr != vTxt && !m.isCompactScreen {
                batStr = "\(batStr) · \(vTxt)"
            }
        }
        if let rng = ctx.s.vehicleRangeKm, rng > 0.1, !m.isCompactScreen {
            batStr = "\(batStr) · 续航\(fmt0(rng))"
        }
        kmDrawStickerText(
            canvas: canvas,
            text: batStr,
            x: cursorX,
            y: dockY,
            size: mSp(m, 18.2),
            weight: .heavy,
            fill: batFill,
            stroke: mood.white,
            strokePct: 9.0,
            align: .left,
            monoDigits: true
        )
    }

    // 3. Right: Priority Frameless Tire Pressure & Temp (`17.5pt`, NO `bar`, 0px hidden when absent!)
    if hasPriorityTirePressure(ctx) {
        let tpFont = mSp(m, 17.5)
        let tpW = tpFont * (m.isCompactScreen ? 13.6 : 14.5)
        let tpH = mPx(m, 26.0)
        let tpRect = DashRect(x: W - rightPad - tpW, y: dockY - tpH * 0.5, width: tpW, height: tpH)
        drawTirePressureWidget(
            canvas: canvas,
            rect: tpRect,
            ctx: ctx,
            pal: pal,
            showFrame: false
        )
    } else if hasNitroTankWidget(s: ctx.s) {
        let nosW = mPx(m, 138.0)
        let nosH = mPx(m, 18.0)
        let nosRect = DashRect(x: W - rightPad - nosW, y: dockY - nosH * 0.5, width: nosW, height: nosH)
        drawNitroGaugeWidget(canvas: canvas, rect: nosRect, m: m, pal: pal, s: ctx.s, showLabel: true)
    }
}

// MARK: - Main Theme Entry (`drawKuromiTheme`)

public func drawKuromiTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "kuromi",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let mood = kmResolveMood(ctx: ctx)
    kmStepAnimBus(ctx: ctx, mood: mood)
    let pal = kmMakeThemePalette(mood)
    let navMix = dClamp(ctx.fx.navMix, 0.0, 1.0)
    let hasTopRightKeepout = ctx.screen.floatingAnchor == .topRight
    let hasTopLeftKeepout = ctx.screen.floatingAnchor == .topLeft

    // Compute responsive Live2D Kuromi stage coordinates (Cruise Showcase <-> Navigation Companion)
    let cruiseKuromiCx = hasTopRightKeepout ? (W * 0.52) : (hasTopLeftKeepout ? (W * 0.48) : (W * 0.615))
    let cruiseKuromiCy = H * 0.482
    let cruiseScale = m.isCompactScreen ? 0.94 : 1.03

    let navKuromiCx = hasTopLeftKeepout ? (W * 0.42) : (hasTopRightKeepout ? (W * 0.625) : (W * 0.66))
    let navKuromiCy = hasTopRightKeepout ? (H * 0.625) : (H * 0.535)
    let navScale = hasTopRightKeepout ? 0.70 : 0.82

    let kuromiCx = dLerp(cruiseKuromiCx, navKuromiCx, navMix)
    let kuromiCy = dLerp(cruiseKuromiCy, navKuromiCy, navMix)
    let kuromiScale = dLerp(cruiseScale, navScale, navMix)

    // 1. Full-bleed Dreamy Kawaii Wallpaper + Live2D Companions + Live2D Kuromi (penetrates keepouts per Spec §2.1!)
    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))
    kmDrawWallpaperBackdrop(canvas: canvas, ctx: ctx, mood: mood)
    kmDrawWallpaperCompanions(
        canvas: canvas,
        ctx: ctx,
        mood: mood,
        kuromiCx: kuromiCx,
        kuromiCy: kuromiCy,
        kuromiScale: kuromiScale
    )
    kmDrawLive2DCharacter(
        canvas: canvas,
        ctx: ctx,
        mood: mood,
        stageCx: kuromiCx,
        stageCy: kuromiCy,
        charScale: kuromiScale
    )
    canvas.restore()

    // 2. All Readable HUD Digits, Gauges, Gear Ladder, Dock & Navigation strictly inside Keepout-Safe Canvas!
    canvas.save()
    canvas.clipOutKeepouts()

    let safeTop = dMax(mPx(m, 14.0), ctx.screen.topInset + mPx(m, 8.0))
    let safeBot = H - mPx(m, 48.0)

    // A) Pluggable Rounded Diary-Style Amap Navigation Viewport when Navigation is active
    if navMix > 0.01 {
        let navW = hasTopRightKeepout ? (W * 0.485) : (W * 0.50)
        let navX = hasTopLeftKeepout ? (W - navW - mPx(m, 16.0)) : dMax(mPx(m, 16.0), ctx.screen.leftInset + mPx(m, 10.0))
        let navRect = DashRect(x: navX, y: safeTop + mPx(m, 2.0), width: navW, height: dMax(mPx(m, 120.0), safeBot - safeTop - mPx(m, 6.0)))
        let slideX = (1.0 - navMix) * (hasTopLeftKeepout ? mPx(m, 42.0) : -mPx(m, 42.0))

        // Soft rounded sticker window clip + subtle pastel border around Navigation Viewport
        let clipP = DashPath()
        let shiftedNav = DashRect(x: navRect.x + slideX, y: navRect.y, width: navRect.width, height: navRect.height)
        let navRad = mPx(m, 22.0)
        clipP.addRoundedRect(shiftedNav, navRad)
        canvas.save()
        canvas.clipPath(path: clipP, evenOdd: false)
        drawNavViewportWidget(
            canvas: canvas,
            slot: SlotPlacement(rect: navRect, alpha: navMix, scale: 1.0),
            slideOffsetX: slideX,
            ctx: ctx,
            pal: pal,
            frameStyle: .seamlessVignette
        )
        canvas.restore()

        canvas.strokePath(
            path: clipP,
            color: rgba(255.0, 255.0, 255.0, 0.82 * navMix),
            lineWidth: mLine(m, 2.6),
            cap: .round,
            join: .round,
            dash: nil
        )
        kmDrawHeart(
            canvas: canvas,
            cx: shiftedNav.maxX - mPx(m, 16.0),
            cy: shiftedNav.minY + mPx(m, 14.0),
            size: mPx(m, 6.5),
            fill: withAlpha(mood.accent, navMix),
            stroke: withAlpha(mood.white, navMix),
            lineWidth: mLine(m, 1.6)
        )
    }

    // B) Cruise Hero Sticker HUD <-> Compact Navigation Side HUD
    if navMix < 0.98 {
        let cruiseAlpha = 1.0 - navMix
        if cruiseAlpha > 0.45 {
            let hudCx = hasTopLeftKeepout ? (W * 0.77) : (hasTopRightKeepout ? (W * 0.215) : (W * 0.255))
            let hasGearRail = ctx.fx.gearMix > 0.08
            kmDrawGearMoodHeader(canvas: canvas, ctx: ctx, mood: mood, cx: hudCx, topY: safeTop + mPx(m, 2.0))
            kmDrawCandySpeedCluster(
                canvas: canvas,
                ctx: ctx,
                mood: mood,
                cx: hudCx,
                cy: safeTop + (safeBot - safeTop) * (hasGearRail ? 0.52 : 0.49),
                compact: false
            )
            kmDrawSharedCandyLoadBar(
                canvas: canvas,
                ctx: ctx,
                mood: mood,
                cx: hudCx,
                y: safeBot - mPx(m, 40.0),
                width: mPx(m, 192.0)
            )
        }
    }

    if navMix >= 0.45 {
        // Navigation active: compact ultra-clear Speed + Power/G positioned cleanly below top-right keepout (or left when topLeft)
        let navHudCx: Double
        let navSpeedCy: Double
        if hasTopRightKeepout {
            navHudCx = W * 0.845
            let keepoutBot = (ctx.screen.floatingKeepout?.maxY ?? (H * 0.54)) + mPx(m, 14.0)
            navSpeedCy = keepoutBot + (safeBot - keepoutBot) * 0.43
        } else if hasTopLeftKeepout {
            navHudCx = W * 0.18
            let keepoutBot = (ctx.screen.floatingKeepout?.maxY ?? (H * 0.54)) + mPx(m, 14.0)
            navSpeedCy = keepoutBot + (safeBot - keepoutBot) * 0.43
        } else {
            navHudCx = W * 0.855
            navSpeedCy = safeTop + (safeBot - safeTop) * 0.50
            kmDrawGearMoodHeader(canvas: canvas, ctx: ctx, mood: mood, cx: navHudCx, topY: safeTop + mPx(m, 4.0))
        }
        kmDrawCandySpeedCluster(canvas: canvas, ctx: ctx, mood: mood, cx: navHudCx, cy: navSpeedCy, compact: true)
        kmDrawSharedCandyLoadBar(
            canvas: canvas,
            ctx: ctx,
            mood: mood,
            cx: navHudCx,
            y: dMin(safeBot - mPx(m, 28.0), navSpeedCy + mPx(m, 58.0)),
            width: mPx(m, 138.0)
        )
    }

    // C) Airy Frameless Bottom Wallpaper Ribbon Dock
    kmDrawBottomDock(canvas: canvas, ctx: ctx, pal: pal, mood: mood)

    canvas.restore()
}

// MARK: - Exclusive Kawaii Angry Tantrum Nitro Effect (`drawKuromiNitro`)

public func drawKuromiNitro(
    canvas: DashCanvas,
    ctx: NitroEffectContext
) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let mix = dClamp(dMax(ctx.fx.activeMix, ctx.fx.takeoverMix), 0.0, 1.0)
    if mix < 0.01 {
        return
    }

    let t = ctx.fx.effectTime
    let pulse = 0.5 + 0.5 * dSin(t * 6.0)
    let hotRose = rgba(238.0, 52.0, 108.0)
    let candyPink = rgba(255.0, 128.0, 168.0)
    let ink = rgba(36.0, 24.0, 38.0)
    let white = rgba(255.0, 255.0, 255.0)

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))

    // 1. Ignition Pop Flash
    if ctx.fx.ignitionFlash > 0.02 {
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
            color: rgba(255.0, 224.0, 236.0, ctx.fx.ignitionFlash * 0.46)
        )
    }

    // 2. 4-Edge Pulsing Angry Strawberry Aura Frame (keeps Kuromi's angry face & speed digits 100% unobstructed!)
    let edgeA = mix * (0.24 + 0.14 * pulse)
    let bandW = mPx(m, 66.0)
    let bandH = mPx(m, 46.0)
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: bandW, height: H),
        x1: 0.0, y1: 0.0, x2: bandW, y2: 0.0,
        colors: [withAlpha(hotRose, edgeA), withAlpha(hotRose, 0.0)]
    )
    canvas.fillLinearGradient(
        rect: DashRect(x: W - bandW, y: 0.0, width: bandW, height: H),
        x1: W, y1: 0.0, x2: W - bandW, y2: 0.0,
        colors: [withAlpha(hotRose, edgeA), withAlpha(hotRose, 0.0)]
    )
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: W, height: bandH),
        x1: 0.0, y1: 0.0, x2: 0.0, y2: bandH,
        colors: [withAlpha(hotRose, edgeA * 0.85), withAlpha(hotRose, 0.0)]
    )
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: H - bandH, width: W, height: bandH),
        x1: 0.0, y1: H, x2: 0.0, y2: H - bandH,
        colors: [withAlpha(hotRose, edgeA * 0.85), withAlpha(hotRose, 0.0)]
    )

    // 3. Cute Manga / Comic Radial Speed-Burst Spikes shooting inward along outer border (smooth breathing, zero flicker!)
    let cx = W * 0.50
    let cy = H * 0.50
    let spikeCount = 28
    for i in 0..<spikeCount {
        let baseAng = (toDouble(i) / toDouble(spikeCount)) * DASH_PI * 2.0
        let jitter = dSin(t * 4.5 + toDouble(i) * 2.3) * 0.012
        let ang = baseAng + jitter
        let ca = dCos(ang)
        let sa = dSin(ang)
        let outerR = dMax(W, H) * 0.76
        let innerR = mPx(m, 238.0 + 32.0 * hashUnit(i, 53) - 14.0 * dSin(t * 5.5 + toDouble(i)))
        let halfSpread = 0.024 + 0.012 * hashUnit(i, 79)
        let p = DashPath()
        p.moveTo(cx + dCos(ang - halfSpread) * outerR, cy + dSin(ang - halfSpread) * outerR)
        p.lineTo(cx + ca * innerR, cy + sa * innerR)
        p.lineTo(cx + dCos(ang + halfSpread) * outerR, cy + dSin(ang + halfSpread) * outerR)
        p.close()
        let col = (i % 2 == 0) ? white : candyPink
        let a = mix * (0.18 + 0.12 * dSin(t * 5.0 + toDouble(i) * 1.9))
        if a > 0.02 {
            canvas.fillPath(path: p, color: withAlpha(col, a))
        }
    }

    // 4. Gently Bouncing Comic Anger Symbols (`💢`) & Hearts around the perimeter!
    for k in 0..<6 {
        let ang = toDouble(k) * (DASH_PI / 3.0) + 0.35 + dSin(t * 1.8 + toDouble(k)) * 0.08
        let rx = W * 0.41
        let ry = H * 0.38
        let px = cx + dCos(ang) * rx
        let py = cy + dSin(ang) * ry
        let pop = 0.88 + 0.18 * (0.5 + 0.5 * dSin(t * 6.0 + toDouble(k) * 1.3))
        if k % 2 == 0 {
            kmDrawAngerVein(
                canvas: canvas,
                cx: px,
                cy: py,
                radius: mPx(m, 16.5 * pop),
                rotDeg: 18.0 + toDouble(k * 22) + dSin(t * 6.0) * 4.0,
                color: withAlpha(white, 0.92 * mix),
                outline: withAlpha(ink, 0.55 * mix),
                lineWidth: mLine(m, 3.2)
            )
        } else {
            kmDrawHeart(
                canvas: canvas,
                cx: px,
                cy: py,
                size: mPx(m, 11.0 * pop),
                fill: withAlpha(hotRose, 0.85 * mix),
                stroke: withAlpha(white, 0.90 * mix),
                lineWidth: mLine(m, 2.2)
            )
        }
    }

    canvas.restore()
}
