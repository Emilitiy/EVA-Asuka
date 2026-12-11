// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Fan-Made Tribute Notice: GPL-3.0-only applies solely to the original Live2D rigging, camera choreography,
// particle FX, and HUD rendering source code in this file. Character concepts ("Kuromi" / "Baku" / "库洛米" / "巴库")
// are fan-made non-commercial tributes inspired by Sanrio.

import Foundation

// @ninebot-theme
// id: kuromi
// name: 库洛米 · 甜酷日记
// shortTag: Live2D 甜心
// subtitle: 多档位探头百变分镜 · 魔法换挡特效 · 暴走生气氮气冲刺
// description: 专为女生打造的粉黑甜酷三丽鸥库洛米 Live2D 动态壁纸主题：每个档位拥有专属趣味镜头与萌系表情（左下大头探出偷瞄打盹、右下歪头乖巧甜笑、C位俏皮 Wink、左侧贴屏傲娇坏笑、左缘横向探头星眸雀跃、近景爱心眼心动全开），切档触发丝滑跳跃轨迹、缎带扫光与漫天爱心星屑特效；开启氮气瞬间爆发 3D 高速射线穿梭、音爆光环与握拳咬牙冒青筋的超萌暴走冲刺形态。
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// version: 1.1.0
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

// MARK: - Gear Mood, Camera Framing & Continuous dt-Integrated Animation Bus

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
    // Dynamic per-gear camera framing! (Normalized to 848x480 Ninebot keepout-safe & clean full-screen)
    let stageXKeepout: Double
    let stageXClean: Double
    let stageY: Double
    let stageScale: Double
    let stageTiltDeg: Double
    let hudOnRightSide: Bool
    let isPeekPose: Bool
    // Live2D pose parameters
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

// Strictly dt-integrated continuous animation & camera-choreography bus
// (NEVER multiply epoch clock `now` by variable frequency!)
private final class KuromiAnimBus {
    var lastStamp: Double = -1.0
    var animTime: Double = 0.0
    var heartTravel: Double = 148.0
    var ginghamDrift: Double = 0.0
    var slipstreamTravel: Double = 0.0
    var magicSpinRad: Double = 0.0
    var earPhase: Double = 0.0
    var tailPhase: Double = 0.0

    // Smoothly damped Live2D joint postures
    var earTiltSmooth: Double = 0.0
    var headTiltSmooth: Double = 0.0
    var armLiftSmooth: Double = 0.0

    // Smoothly damped multi-gear camera framing & HUD choreography
    var stageCxSmooth: Double = -1.0
    var stageCySmooth: Double = -1.0
    var stageScaleSmooth: Double = 1.0
    var stageTiltSmooth: Double = 0.0
    var hudCxSmooth: Double = -1.0

    // Rich unified shift-FX timer (fires on BOTH BLE gear shifts AND GPS mood tier transitions!)
    var lastMoodKey: String = ""
    var fxShiftTimer: Double = 99.0
    var fxShiftDir: Int = 1
    var fxOriginCx: Double = 424.0
    var fxOriginCy: Double = 240.0

    init() {}
}

private let gKuromiBus = KuromiAnimBus()

private func kmPeriodicRad(_ t: Double, _ periodSec: Double) -> Double {
    let p = dMax(0.05, periodSec)
    let cyc = dRem(dAbs(t), p)
    return (cyc / p) * DASH_PI * 2.0
}

private func kmSqrt(_ x: Double) -> Double {
    if x <= 0.0 {
        return 0.0
    }
    var g = x > 1.0 ? x * 0.5 : 1.0
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    g = 0.5 * (g + x / g)
    return g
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

// Plush round-join Sanrio sticker text (uses 8-way circular cap-round outline for large hero numbers)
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

// MARK: - Cute Vector Ornaments (Hearts, Sparkles, Skulls, Anger Veins, Magic Circles)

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

// MARK: - Multi-Shot Dynamic Camera Gear Profiles ("不同档位不同景别与角落探头分镜!")

private func kmMoodForGearLabel(_ label: String) -> KuromiMoodProfile {
    if label == "A" || label == "P" || label == "0" {
        // Shot 1: GIANT BIG-HEAD BOTTOM-LEFT CORNER PEEK! (左下角超大头斜探出来打瞌睡吹泡泡!)
        return KuromiMoodProfile(
            key: "A",
            badgeTitle: "角落打盹",
            faceSprite: "kuromi_face_sleepy",
            allowBlink: false,
            bgTop: rgba(255.0, 206.0, 224.0),
            bgMid: rgba(255.0, 224.0, 236.0),
            bgBot: rgba(248.0, 214.0, 238.0),
            accent: rgba(242.0, 122.0, 168.0),
            accentDeep: rgba(204.0, 76.0, 128.0),
            glow: rgba(255.0, 162.0, 198.0),
            stageXKeepout: 0.135,
            stageXClean: 0.185,
            stageY: 0.855,
            stageScale: 1.44,
            stageTiltDeg: 14.5,
            hudOnRightSide: true,
            isPeekPose: true,
            earTiltDeg: -4.5,
            headTiltDeg: 3.0,
            armLiftDeg: -4.0,
            wagSpeed: 0.75,
            wagAmpDeg: 6.0
        )
    } else if label == "E" || label == "1" {
        // Shot 2: BOTTOM-RIGHT / LOWER-STAGE SWEET PEEK-UP! (右下边缘歪头探出乖巧甜笑挥手!)
        return KuromiMoodProfile(
            key: "E",
            badgeTitle: "探头甜心",
            faceSprite: "kuromi_face_sweet",
            allowBlink: true,
            bgTop: rgba(255.0, 194.0, 218.0),
            bgMid: rgba(255.0, 218.0, 233.0),
            bgBot: rgba(255.0, 236.0, 245.0),
            accent: rgba(255.0, 108.0, 162.0),
            accentDeep: rgba(214.0, 68.0, 124.0),
            glow: rgba(255.0, 150.0, 192.0),
            stageXKeepout: 0.565,
            stageXClean: 0.655,
            stageY: 0.785,
            stageScale: 1.34,
            stageTiltDeg: -11.0,
            hudOnRightSide: false,
            isPeekPose: true,
            earTiltDeg: 0.8,
            headTiltDeg: -2.0,
            armLiftDeg: 14.0,
            wagSpeed: 1.15,
            wagAmpDeg: 10.5
        )
    } else if label == "D" || label == "C" || label == "2" {
        // Shot 3: CLASSIC FULL-BODY WALLPAPER SHOWCASE! (跃上棉花糖云朵全身站姿俏皮 Wink!)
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
            stageXKeepout: 0.520,
            stageXClean: 0.615,
            stageY: 0.482,
            stageScale: 1.03,
            stageTiltDeg: 0.0,
            hudOnRightSide: false,
            isPeekPose: false,
            earTiltDeg: 2.8,
            headTiltDeg: -3.6,
            armLiftDeg: 11.5,
            wagSpeed: 1.55,
            wagAmpDeg: 13.5
        )
    } else if label == "S" || label == "F" || label == "3" {
        // Shot 4: SASSY LOWER-LEFT CLOSE-UP LEAN! (左侧近景大特写斜身贴屏傲娇坏笑!)
        return KuromiMoodProfile(
            key: label,
            badgeTitle: "贴屏坏笑",
            faceSprite: "kuromi_face_smirk",
            allowBlink: true,
            bgTop: rgba(252.0, 172.0, 208.0),
            bgMid: rgba(244.0, 194.0, 234.0),
            bgBot: rgba(232.0, 196.0, 252.0),
            accent: rgba(242.0, 74.0, 148.0),
            accentDeep: rgba(186.0, 48.0, 118.0),
            glow: rgba(255.0, 118.0, 182.0),
            stageXKeepout: 0.150,
            stageXClean: 0.210,
            stageY: 0.735,
            stageScale: 1.32,
            stageTiltDeg: 9.0,
            hudOnRightSide: true,
            isPeekPose: true,
            earTiltDeg: 4.5,
            headTiltDeg: 2.5,
            armLiftDeg: 16.0,
            wagSpeed: 1.95,
            wagAmpDeg: 16.0
        )
    } else if label == "X1" || label == "x1" || label == "4" {
        // Shot 5: FAR-LEFT SCREEN-EDGE SIDEWAYS PEEK! (左边缘横向探出半个大头星眸闪耀偷看!)
        return KuromiMoodProfile(
            key: label,
            badgeTitle: "侧探星眸",
            faceSprite: "kuromi_face_star",
            allowBlink: true,
            bgTop: rgba(248.0, 168.0, 214.0),
            bgMid: rgba(238.0, 188.0, 244.0),
            bgBot: rgba(224.0, 196.0, 255.0),
            accent: rgba(232.0, 78.0, 172.0),
            accentDeep: rgba(172.0, 52.0, 138.0),
            glow: rgba(255.0, 206.0, 112.0),
            stageXKeepout: 0.095,
            stageXClean: 0.125,
            stageY: 0.565,
            stageScale: 1.34,
            stageTiltDeg: 21.0,
            hudOnRightSide: true,
            isPeekPose: true,
            earTiltDeg: 6.2,
            headTiltDeg: -1.5,
            armLiftDeg: 22.0,
            wagSpeed: 2.25,
            wagAmpDeg: 18.0
        )
    } else if label == "X2" || label == "x2" {
        // Shot 6: HERO CLOSE-UP HEART-EYES IDOL STAGE! (C位偏右大近景爱心眼心动暴走!)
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
            stageXKeepout: 0.545,
            stageXClean: 0.635,
            stageY: 0.585,
            stageScale: 1.24,
            stageTiltDeg: -4.5,
            hudOnRightSide: false,
            isPeekPose: false,
            earTiltDeg: 7.4,
            headTiltDeg: 2.0,
            armLiftDeg: 24.0,
            wagSpeed: 2.55,
            wagAmpDeg: 19.5
        )
    }
    return kmMoodForGearLabel("D")
}

private func kmResolveMood(ctx: DashThemeContext) -> KuromiResolvedMood {
    let gearOn = ctx.fx.gearMix > 0.15
    let speed = dMax(0.0, ctx.s.speedKmh)
    var currProfile = kmMoodForGearLabel("D")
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
        let activeShift = (prevLab != gLab) && elapsed >= 0.0 && elapsed < 0.85
        isShifting = activeShift
        shiftRaw = activeShift ? dClamp(elapsed / 0.80, 0.0, 1.0) : 1.0
        shiftPulse = activeShift ? dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0) : 0.0
    } else {
        if speed < 1.5 {
            currProfile = kmMoodForGearLabel("A")
        } else if speed < 20.0 {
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

    // Also include our bus's unified shift timer so even non-BLE speed-tier changes enjoy full transition FX!
    if !isShifting && gKuromiBus.fxShiftTimer < 0.82 {
        isShifting = true
        shiftRaw = dClamp(gKuromiBus.fxShiftTimer / 0.82, 0.0, 1.0)
        shiftPulse = dMax(shiftPulse, 1.0 - shiftRaw)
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
    let angryMix = dClamp(dMax(ctx.fx.nitroMix, nitroActiveRaw * 0.94), 0.0, 1.0)
    if angryMix > 0.01 {
        let angryPinkTop = rgba(246.0, 138.0, 172.0)
        let angryPinkMid = rgba(248.0, 166.0, 188.0)
        let angryPinkBot = rgba(242.0, 132.0, 168.0)
        bgTop = mixColor(bgTop, angryPinkTop, angryMix)
        bgMid = mixColor(bgMid, angryPinkMid, angryMix)
        bgBot = mixColor(bgBot, angryPinkBot, angryMix)
        accent = mixColor(accent, rgba(238.0, 46.0, 106.0), angryMix)
        accentDeep = mixColor(accentDeep, rgba(178.0, 22.0, 74.0), angryMix)
        glow = mixColor(glow, rgba(255.0, 86.0, 140.0), angryMix)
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

private func kmStepAnimBus(ctx: DashThemeContext, mood: KuromiResolvedMood) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let now = ctx.now
    let hasTopRightKeepout = ctx.screen.floatingAnchor == .topRight
    let hasTopLeftKeepout = ctx.screen.floatingAnchor == .topLeft
    let angry = mood.angryMix

    // Resolve target camera stage for current gear (and zoom-punch into center-right combat stage on Angry Nitro!)
    let gearNormX = (hasTopRightKeepout || hasTopLeftKeepout) ? mood.active.stageXKeepout : mood.active.stageXClean
    var targetStageCx = W * (hasTopLeftKeepout ? (1.0 - gearNormX) : gearNormX)
    var targetStageCy = H * mood.active.stageY
    var targetStageScale = mood.active.stageScale * (m.isCompactScreen ? 0.92 : 1.0)
    var targetStageTilt = hasTopLeftKeepout ? -mood.active.stageTiltDeg : mood.active.stageTiltDeg

    let nitroStageCx = W * (hasTopRightKeepout ? 0.525 : (hasTopLeftKeepout ? 0.475 : 0.615))
    let nitroStageCy = H * 0.485
    let nitroStageScale = (m.isCompactScreen ? 1.00 : 1.12)
    if angry > 0.01 {
        targetStageCx = dLerp(targetStageCx, nitroStageCx, angry)
        targetStageCy = dLerp(targetStageCy, nitroStageCy, angry)
        targetStageScale = dLerp(targetStageScale, nitroStageScale, angry)
        targetStageTilt = dLerp(targetStageTilt, 0.0, angry)
    }

    // Resolve target HUD center X so Speedometer smoothly swaps sides whenever Kuromi peeks from the left!
    let hudRightForGear = mood.active.hudOnRightSide && (angry < 0.45)
    var targetHudCx: Double
    if hasTopLeftKeepout {
        targetHudCx = hudRightForGear ? (W * 0.48) : (W * 0.77)
    } else if hasTopRightKeepout {
        // Right keepout starts at x=642 (0.757 W); W*0.560 = 475 keeps speed ring 100% clear of left-peeking Kuromi AND 65px clear of x=642!
        targetHudCx = hudRightForGear ? (W * 0.560) : (W * 0.215)
    } else {
        targetHudCx = hudRightForGear ? (W * 0.665) : (W * 0.255)
    }

    let rawDt = gKuromiBus.lastStamp < 0.0 ? 0.0 : (now - gKuromiBus.lastStamp)
    gKuromiBus.lastStamp = now

    if ctx.fx.didSnap || rawDt <= 0.0 || rawDt > 1.0 || gKuromiBus.stageCxSmooth < 0.0 {
        gKuromiBus.earTiltSmooth = mood.active.earTiltDeg
        gKuromiBus.headTiltSmooth = mood.active.headTiltDeg
        gKuromiBus.armLiftSmooth = mood.active.armLiftDeg
        gKuromiBus.stageCxSmooth = targetStageCx
        gKuromiBus.stageCySmooth = targetStageCy
        gKuromiBus.stageScaleSmooth = targetStageScale
        gKuromiBus.stageTiltSmooth = targetStageTilt
        gKuromiBus.hudCxSmooth = targetHudCx
        gKuromiBus.lastMoodKey = mood.active.key
        return
    }

    let dt = dClamp(rawDt, 0.0, 0.10)
    let sf = dClamp(ctx.fx.speedFrac, 0.0, 1.0)

    // Detect mood/gear transition to fire our multi-layer Kawaii Shift Curtain & Confetti FX!
    if gKuromiBus.lastMoodKey != mood.active.key {
        if !gKuromiBus.lastMoodKey.isEmpty {
            gKuromiBus.fxOriginCx = gKuromiBus.stageCxSmooth
            gKuromiBus.fxOriginCy = gKuromiBus.stageCySmooth
            gKuromiBus.fxShiftTimer = 0.0
            gKuromiBus.fxShiftDir = (ctx.fx.gearShiftDirection != 0) ? ctx.fx.gearShiftDirection : (targetStageCx >= gKuromiBus.stageCxSmooth ? 1 : -1)
        }
        gKuromiBus.lastMoodKey = mood.active.key
    }
    if gKuromiBus.fxShiftTimer < 10.0 {
        gKuromiBus.fxShiftTimer += dt
    }

    // Strictly dt-integrated continuous phases (0.00px teleport under acceleration or Nitro!)
    gKuromiBus.animTime += dt
    gKuromiBus.heartTravel += dt * (18.0 + 34.0 * sf + 95.0 * angry)
    gKuromiBus.ginghamDrift += dt * (6.0 + 10.0 * sf + 48.0 * angry)
    gKuromiBus.slipstreamTravel += dt * (180.0 + 420.0 * sf + 920.0 * angry)
    gKuromiBus.magicSpinRad = dRem(gKuromiBus.magicSpinRad + dt * (0.45 + 0.85 * sf + 2.4 * angry), DASH_PI * 2.0)
    gKuromiBus.earPhase += dt * (2.1 + 1.6 * sf + 3.2 * angry)
    let wagFreq = dLerp(mood.active.wagSpeed, 3.2, angry)
    gKuromiBus.tailPhase += dt * (wagFreq * 2.1)

    // Silky exponential camera & joint damping (`tau ~ 0.16..0.20s` gives snappy anime camera glide!)
    let camTau = angry > 0.35 ? 0.12 : 0.18
    gKuromiBus.stageCxSmooth = reactiveExpEase(gKuromiBus.stageCxSmooth, targetStageCx, dt, camTau)
    gKuromiBus.stageCySmooth = reactiveExpEase(gKuromiBus.stageCySmooth, targetStageCy, dt, camTau)
    gKuromiBus.stageScaleSmooth = reactiveExpEase(gKuromiBus.stageScaleSmooth, targetStageScale, dt, camTau)
    gKuromiBus.stageTiltSmooth = reactiveExpEase(gKuromiBus.stageTiltSmooth, targetStageTilt, dt, camTau)
    gKuromiBus.hudCxSmooth = reactiveExpEase(gKuromiBus.hudCxSmooth, targetHudCx, dt, 0.17)

    gKuromiBus.earTiltSmooth = reactiveExpEase(gKuromiBus.earTiltSmooth, mood.active.earTiltDeg, dt, 0.18)
    gKuromiBus.headTiltSmooth = reactiveExpEase(gKuromiBus.headTiltSmooth, mood.active.headTiltDeg, dt, 0.20)
    gKuromiBus.armLiftSmooth = reactiveExpEase(gKuromiBus.armLiftSmooth, mood.active.armLiftDeg, dt, 0.18)
}

private func kmMakeThemePalette(_ mood: KuromiResolvedMood) -> DashThemePalette {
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

// MARK: - Dreamy Wallpaper Backdrop + Magic Circle + High-Speed Slipstreams + Rich Shift FX

private func kmDrawKawaiiMagicCircle(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    cx: Double,
    cy: Double,
    scale: Double
) {
    let m = ctx.metrics
    let angry = mood.angryMix
    let spin = gKuromiBus.magicSpinRad
    let baseR = mPx(m, 122.0) * scale

    // Outer rotating lace-dot magic ring behind Kuromi
    let ringCol = angry > 0.4 ? rgba(255.0, 255.0, 255.0, 0.46) : rgba(255.0, 255.0, 255.0, 0.52)
    canvas.drawArc(
        cx: cx, cy: cy, radius: baseR,
        startDeg: 0.0, endDeg: 360.0,
        color: ringCol,
        lineWidth: mLine(m, 2.0),
        cap: .round
    )
    canvas.drawArc(
        cx: cx, cy: cy, radius: baseR * 0.84,
        startDeg: 0.0, endDeg: 360.0,
        color: withAlpha(mood.accent, 0.24 + 0.18 * angry),
        lineWidth: mLine(m, 1.6),
        cap: .round
    )

    // 8 Orbiting Hearts & 4-Point Stars spinning on the magic circle!
    for i in 0..<8 {
        let ang = spin + toDouble(i) * (DASH_PI * 0.25)
        let ox = cx + dCos(ang) * baseR
        let oy = cy + dSin(ang) * baseR
        if i % 2 == 0 {
            kmDrawHeart(
                canvas: canvas,
                cx: ox,
                cy: oy,
                size: mPx(m, 6.2) * scale,
                fill: withAlpha(mood.accent, 0.62)
            )
        } else {
            kmDrawSparkle4(
                canvas: canvas,
                cx: ox,
                cy: oy,
                rx: mPx(m, 6.5) * scale,
                ry: mPx(m, 6.5) * scale,
                color: rgba(255.0, 255.0, 255.0, 0.78)
            )
        }
    }

    // Roaring Strawberry-Flame Battle Aura behind Kuromi during Angry Nitro!
    if angry > 0.05 {
        let t = gKuromiBus.animTime
        for f in 0..<9 {
            let frac = toDouble(f) / 8.0 - 0.5
            let fx = cx + frac * baseR * 1.35
            let flameH = mPx(m, 95.0 + 48.0 * dSin(t * 7.5 + toDouble(f) * 1.4)) * scale * angry
            let fw = mPx(m, 26.0 + 10.0 * hashUnit(f, 37)) * scale
            let fy = cy + mPx(m, 34.0) * scale
            let p = DashPath()
            p.moveTo(fx - fw, fy)
            p.quadTo(fx - fw * 0.4, fy - flameH * 0.65, fx + dSin(t * 6.0 + toDouble(f)) * mPx(m, 10.0), fy - flameH)
            p.quadTo(fx + fw * 0.4, fy - flameH * 0.65, fx + fw, fy)
            p.close()
            let col = (f % 2 == 0) ? rgba(255.0, 72.0, 128.0, 0.30 * angry) : rgba(255.0, 240.0, 246.0, 0.34 * angry)
            canvas.fillPath(path: p, color: col)
        }
    }
}

private func kmDrawGearShiftTransitionFX(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    mood: KuromiResolvedMood,
    destCx: Double,
    destCy: Double
) {
    let shiftProg: Double
    if gKuromiBus.fxShiftTimer < 0.85 {
        shiftProg = dClamp(gKuromiBus.fxShiftTimer / 0.85, 0.0, 1.0)
    } else if mood.isShifting && mood.shiftRaw < 0.98 {
        shiftProg = mood.shiftRaw
    } else {
        return
    }

    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let fade = (1.0 - shiftProg) * (1.0 - shiftProg)

    // 1. Diagonal Satin Silk Ribbon Wipe sweeping across the wallpaper!
    let dirSign = gKuromiBus.fxShiftDir >= 0 ? 1.0 : -1.0
    let sweepX = dirSign > 0.0 ? dLerp(-H * 0.6, W + H * 0.4, smoothstep(shiftProg)) : dLerp(W + H * 0.4, -H * 0.6, smoothstep(shiftProg))
    for r in 0..<3 {
        let off = toDouble(r - 1) * mPx(m, 54.0)
        let rw = mLine(m, r == 1 ? 42.0 : 18.0)
        let col = r == 1 ? rgba(255.0, 255.0, 255.0, 0.34 * fade) : withAlpha(mood.accent, 0.24 * fade)
        canvas.drawLine(
            x1: sweepX + off, y1: -mPx(m, 20.0),
            x2: sweepX + off - H * 0.55, y2: H + mPx(m, 20.0),
            color: col,
            width: rw,
            cap: .round
        )
    }

    // 2. Trail of Sparkles & Hearts along Kuromi's Hop Path (`fxOrigin -> dest`)!
    for s in 0..<7 {
        let u = toDouble(s) / 6.0
        if u > shiftProg + 0.15 {
            continue
        }
        let arcY = -mPx(m, 44.0) * dSin(u * DASH_PI)
        let tx = dLerp(gKuromiBus.fxOriginCx, destCx, u)
        let ty = dLerp(gKuromiBus.fxOriginCy, destCy, u) + arcY
        let trailA = dClamp(1.0 - dAbs(shiftProg - u) * 1.8, 0.0, 1.0) * fade * 1.25
        if trailA > 0.03 {
            if s % 2 == 0 {
                kmDrawHeart(canvas: canvas, cx: tx, cy: ty, size: mPx(m, 8.0 + 4.0 * u), fill: withAlpha(mood.accent, trailA))
            } else {
                kmDrawSparkle4(canvas: canvas, cx: tx, cy: ty, rx: mPx(m, 9.5), ry: mPx(m, 11.5), color: rgba(255.0, 255.0, 255.0, trailA))
            }
        }
    }

    // 3. Dual Expanding Magical Shockwave Rings + 14 Confetti Hearts & Stars Fountain at Kuromi's Stage!
    let ring1 = mPx(m, 42.0 + 195.0 * shiftProg)
    let ring2 = mPx(m, 22.0 + 135.0 * shiftProg)
    canvas.drawArc(
        cx: destCx, cy: destCy, radius: ring1,
        startDeg: 0.0, endDeg: 360.0,
        color: rgba(255.0, 255.0, 255.0, 0.72 * fade),
        lineWidth: mLine(m, 4.4 * (1.0 - shiftProg * 0.5)),
        cap: .round
    )
    canvas.drawArc(
        cx: destCx, cy: destCy, radius: ring2,
        startDeg: 0.0, endDeg: 360.0,
        color: withAlpha(mood.accent, 0.62 * fade),
        lineWidth: mLine(m, 3.0 * (1.0 - shiftProg * 0.5)),
        cap: .round
    )

    for k in 0..<14 {
        let ang = toDouble(k) * (DASH_PI * 2.0 / 14.0) + shiftProg * 0.65
        let speedBurst = mPx(m, 55.0 + 155.0 * hashUnit(k, 113)) * smoothstep(shiftProg)
        let gravityDrop = mPx(m, 32.0) * shiftProg * shiftProg
        let px = destCx + dCos(ang) * speedBurst
        let py = destCy + dSin(ang) * speedBurst * 0.82 + gravityDrop
        let sz = mPx(m, (7.0 + 4.5 * hashUnit(k, 137)) * (1.0 - shiftProg * 0.35))
        if k % 3 == 0 {
            kmDrawHeart(
                canvas: canvas,
                cx: px,
                cy: py,
                size: sz,
                fill: withAlpha(mood.accent, 0.92 * fade),
                stroke: rgba(255.0, 255.0, 255.0, 0.85 * fade),
                lineWidth: mLine(m, 1.5)
            )
        } else if k % 3 == 1 {
            kmDrawSparkle4(
                canvas: canvas,
                cx: px,
                cy: py,
                rx: sz * 1.1,
                ry: sz * 1.3,
                color: withAlpha(k % 2 == 0 ? mood.white : rgba(255.0, 216.0, 108.0), 0.95 * fade)
            )
        } else {
            canvas.fillCircle(cx: px, cy: py, radius: sz * 0.45, color: rgba(255.0, 255.0, 255.0, 0.80 * fade))
        }
    }
}

private func kmDrawWallpaperBackdrop(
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
    let fullRect = DashRect(x: 0.0, y: 0.0, width: W, height: H)
    let t = gKuromiBus.animTime
    let angry = mood.angryMix
    let sf = dClamp(ctx.fx.speedFrac, 0.0, 1.0)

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

        // 2. Soft diagonal candy-gingham pastel plaid ribbons (accelerates smoothly with speed & Nitro!)
        let stripeStep = mPx(m, 68.0)
        let stripeW = mLine(m, 16.0)
        let ginghamAlpha = 0.17 - 0.06 * angry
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
                    color: withAlpha(mood.accent, 0.055),
                    width: stripeW * 0.65,
                    cap: .butt
                )
                sx2 += stripeStep * 1.25
            }
        }

        // 3. Soft cotton-candy cloud puffs along the lower wallpaper horizon
        let cloudBaseY = H - mPx(m, 26.0)
        let cloudBob = dSin(kmPeriodicRad(t, 5.2)) * mPx(m, 3.0)
        let cloudAlpha = 0.42 * (1.0 - angry * 0.50)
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

    // 4. High-Speed Diagonal Wind Slipstreams (subtle breeze at high cruise, BLAZING fast slipstreams in Angry Nitro!)
    let slipStrength = dClamp((sf - 0.38) * 0.65 + angry * 1.0, 0.0, 1.0)
    if slipStrength > 0.03 {
        let spanX = W + mPx(m, 260.0)
        let slipDist = gKuromiBus.slipstreamTravel * mPx(m, 1.0)
        let lineCount = angry > 0.25 ? 18 : 10
        for i in 0..<lineCount {
            let seedX = hashUnit(i, 151)
            let seedY = hashUnit(i, 173)
            let rate = 0.75 + 0.55 * hashUnit(i, 191)
            let xProg = dRem(seedX * spanX + slipDist * rate, spanX)
            let x1 = W + mPx(m, 130.0) - xProg
            let y1 = mPx(m, 18.0) + seedY * (H - mPx(m, 36.0))
            let len = mPx(m, (55.0 + 85.0 * rate) * (0.55 + 0.75 * angry))
            let col = (i % 3 == 0)
                ? withAlpha(mood.accent, (0.20 + 0.28 * angry) * slipStrength)
                : rgba(255.0, 255.0, 255.0, (0.28 + 0.34 * angry) * slipStrength)
            canvas.drawLine(
                x1: x1, y1: y1,
                x2: x1 + len, y2: y1 - len * 0.18,
                color: col,
                width: mLine(m, 1.8 + 1.8 * angry * rate),
                cap: .round
            )
        }
    }

    // 5. Rotating Kawaii Magic Circle & Angry Flame Halo right behind Kuromi!
    kmDrawKawaiiMagicCircle(
        canvas: canvas,
        ctx: ctx,
        mood: mood,
        cx: kuromiCx,
        cy: kuromiCy - mPx(m, 10.0) * kuromiScale,
        scale: kuromiScale
    )

    // 6. Delicate Sanrio white scallop lace ribbon along top & bottom screen edges
    let laceR = mPx(m, 13.5)
    let laceStep = laceR * 1.65
    let laceAlpha = 0.48 - 0.14 * angry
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

    // 7. Drifting Wallpaper Polka-Hearts, Mini Skulls & Sparkles (strictly dt-integrated `heartTravel`)
    let spanH = H + mPx(m, 56.0)
    let travel = gKuromiBus.heartTravel * mPx(m, 1.0)
    for i in 0..<16 {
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
            let pop = 0.88 + 0.16 * dSin(t * 5.5 + toDouble(i))
            kmDrawAngerVein(
                canvas: canvas,
                cx: px,
                cy: py,
                radius: mPx(m, 11.5 * pop),
                rotDeg: 14.0 + toDouble(i * 17),
                color: rgba(255.0, 255.0, 255.0, 0.78 * edgeFade * angry),
                outline: withAlpha(mood.accentDeep, 0.30 * edgeFade * angry),
                lineWidth: mLine(m, 2.4)
            )
        } else if i % 4 == 0 {
            let hr = mPx(m, 6.4 + 3.8 * hashUnit(i, 89))
            kmDrawHeart(
                canvas: canvas,
                cx: px,
                cy: py,
                size: hr,
                fill: withAlpha(i % 8 == 0 ? mood.white : mood.accent, (0.38 + 0.20 * angry) * edgeFade)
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
            let kr = mPx(m, 5.8 + 4.2 * tw)
            kmDrawSparkle4(
                canvas: canvas,
                cx: px,
                cy: py,
                rx: kr,
                ry: kr * 1.2,
                color: rgba(255.0, 255.0, 255.0, 0.66 * edgeFade * tw)
            )
        }
    }

    // 8. Multi-Layer Gear-Shift Ribbon Wipe, Hop Sparkle Trail & Confetti Burst!
    kmDrawGearShiftTransitionFX(
        canvas: canvas,
        ctx: ctx,
        mood: mood,
        destCx: kuromiCx,
        destCy: kuromiCy
    )
}

// MARK: - Floating Wallpaper Companion Stickers (Follow Kuromi Across All Peek & Stage Shots!)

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
    let onLeftHalf = kuromiCx < W * 0.36

    // 1) Flying Chibi Baku sidekick — automatically orbits to Kuromi's open inner side when she peeks from a corner!
    let bakuBob = dSin(kmPeriodicRad(t, 2.5)) * mPx(m, 6.5)
    let bakuRot = dSin(kmPeriodicRad(t, 3.3)) * 6.0 + angry * dSin(t * 9.5) * 5.0
    let naturalSideX = onLeftHalf ? mPx(m, 118.0) : -mPx(m, 136.0)
    let naturalSideY = (kuromiCy > H * 0.66) ? -mPx(m, 152.0) : -mPx(m, 86.0)
    let bakuOffX = dLerp(naturalSideX, mPx(m, 54.0) * kuromiScale, navMix)
    let bakuOffY = dLerp(naturalSideY, -mPx(m, 156.0) * kuromiScale, navMix)
    let bakuX = dClamp(kuromiCx + bakuOffX, mPx(m, 52.0), W - mPx(m, 56.0))
    let bakuY = dClamp(kuromiCy + bakuOffY + bakuBob, mPx(m, 68.0), H - mPx(m, 86.0))
    let bakuSize = mPx(m, 76.0) * (0.98 - 0.16 * navMix)
    canvas.drawImage(
        name: "kuromi_baku",
        cx: bakuX,
        cy: bakuY,
        width: bakuSize,
        height: bakuSize,
        anchorX: 0.5,
        anchorY: 0.5,
        rotationDeg: bakuRot,
        scaleX: onLeftHalf ? -1.0 : 1.0,
        scaleY: 1.0,
        alpha: 0.96,
        additive: false
    )

    // 2) Magical Pink Heart Wand & Strawberry Cupcake sticker decals
    let stickerAlpha = (1.0 - navMix) * (1.0 - angry * 0.30)
    if stickerAlpha > 0.04 {
        let wandBob = dSin(kmPeriodicRad(t + 0.9, 3.1)) * mPx(m, 5.5)
        let wandX = onLeftHalf
            ? dMin(W - mPx(m, 74.0), kuromiCx + mPx(m, 138.0))
            : dMin(W - mPx(m, 68.0), kuromiCx + mPx(m, 132.0) * dMin(1.1, kuromiScale))
        let wandY = dClamp(kuromiCy - mPx(m, 34.0) + wandBob, mPx(m, 86.0), H - mPx(m, 92.0))
        let wandSz = mPx(m, 66.0)
        canvas.drawImage(
            name: "kuromi_charm_wand",
            cx: wandX,
            cy: wandY,
            width: wandSz,
            height: wandSz,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: dSin(kmPeriodicRad(t, 3.8)) * 8.5,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: 0.92 * stickerAlpha,
            additive: false
        )

        let cakeBob = dSin(kmPeriodicRad(t + 1.8, 3.6)) * mPx(m, 4.5)
        let hasTopRightBox = ctx.screen.floatingAnchor == .topRight
        let cakeX = hasTopRightBox ? (W - mPx(m, 68.0)) : (W - mPx(m, 86.0))
        let cakeY = hasTopRightBox ? (H - mPx(m, 112.0) + cakeBob) : (mPx(m, 102.0) + cakeBob)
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
    // Sits snugly beneath her feet in full-body mode, or perches as a cute corner wallpaper watermark in big-head peek poses!
    let logoAlpha = dClamp(1.0 - navMix * 1.25, 0.0, 1.0)
    if logoAlpha > 0.03 {
        let hasTopRightBox = ctx.screen.floatingAnchor == .topRight
        let angryBounce = angry * (0.5 - 0.5 * dCos(t * 11.5)) * mPx(m, 6.0)
        let isLowPeek = (kuromiCy > H * 0.535) && (angry < 0.45)
        let logoW = mPx(m, isLowPeek ? 152.0 : (hasTopRightBox ? 166.0 : 186.0)) * (1.0 + 0.06 * angry)
        let logoH = logoW * (116.0 / 360.0)
        let logoX: Double
        let logoY: Double
        if isLowPeek {
            logoX = hasTopRightBox ? (W - mPx(m, 122.0)) : (onLeftHalf ? (W - mPx(m, 136.0)) : mPx(m, 136.0))
            logoY = H - mPx(m, 76.0)
        } else {
            logoX = dClamp(kuromiCx + mPx(m, 4.0), mPx(m, 110.0), W - mPx(m, 110.0))
            logoY = dMin(H - mPx(m, 62.0), kuromiCy + mPx(m, 146.0) * kuromiScale - angryBounce)
        }
        canvas.drawImage(
            name: "kuromi_logo",
            cx: logoX,
            cy: logoY,
            width: logoW,
            height: logoH,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: isLowPeek ? -3.0 : (angry * dSin(t * 11.5) * 1.5),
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
    if mood.angryMix >= 0.35 {
        return "kuromi_face_angry"
    }
    if (mood.isShifting && mood.shiftRaw < 0.34) || gKuromiBus.fxShiftTimer < 0.28 {
        return "kuromi_face_shift"
    }
    if !mood.active.allowBlink {
        return mood.active.faceSprite
    }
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
    charScale: Double,
    stageTiltDeg: Double
) {
    let m = ctx.metrics
    let t = gKuromiBus.animTime
    let speedFrac = ctx.fx.speedFrac
    let angry = mood.angryMix

    // Playful duck-and-peek U-arc when swapping left<->right sides (so Kuromi ducks under the speedometer and pops up on the other side!),
    // or bouncy upward hop when shifting on the same side!
    let activeShiftT = gKuromiBus.fxShiftTimer < 0.72 ? (gKuromiBus.fxShiftTimer / 0.72) : (mood.isShifting ? mood.shiftRaw : 1.0)
    let isCrossScreenSwap = dAbs(stageCx - gKuromiBus.fxOriginCx) > ctx.screen.width * 0.16
    let shiftArcHop: Double
    if activeShiftT < 1.0 {
        let wave = dSin(activeShiftT * DASH_PI)
        shiftArcHop = isCrossScreenSwap ? (mPx(m, 68.0) * wave) : (-mPx(m, 26.0) * wave * (1.0 - activeShiftT * 0.2))
    } else {
        shiftArcHop = 0.0
    }
    let shiftPopScale = activeShiftT < 1.0
        ? (1.0 + 0.11 * dSin(activeShiftT * DASH_PI) * (1.0 - activeShiftT * 0.3))
        : 1.0
    let shiftSquash = activeShiftT < 1.0
        ? (0.048 * dSin(activeShiftT * DASH_PI * 2.0) * (1.0 - activeShiftT))
        : 0.0

    let sc = mPx(m, 0.66) * charScale * shiftPopScale
    let rigW = 440.0 * sc
    let rigH = 496.0 * sc
    let faceW = 300.0 * sc
    let faceH = 280.0 * sc

    let breath = dSin(kmPeriodicRad(t, 2.7))
    let delayed = dSin(kmPeriodicRad(t - 0.36, 2.7))
    let sway = dSin(kmPeriodicRad(t, 4.0))

    // Energetic C-infinity angry Nitro stomp (~2.1 Hz lively rush, zero high-frequency buzz!)
    let angryStomp = (0.5 - 0.5 * dCos(t * 13.0)) * angry
    let angryWiggle = dSin(t * 13.0) * angry

    // Glowing pastel aura behind Kuromi
    let haloR = mPx(m, 142.0 + 34.0 * angry) * charScale
    canvas.drawRadialGlow(
        cx: stageCx,
        cy: stageCy - mPx(m, 12.0) * charScale,
        radius: haloR,
        innerColor: withAlpha(angry > 0.35 ? mood.white : mood.glow, 0.46 + 0.22 * angry),
        outerColor: rgba(255.0, 255.0, 255.0, 0.0)
    )

    // Soft oval plush ground shadow when standing full-body on stage
    if stageCy < ctx.screen.height * 0.62 {
        let shadowY = stageCy + rigH * 0.255
        let shadowRx = rigW * (0.21 - 0.025 * angryStomp)
        canvas.drawRadialGlow(
            cx: stageCx,
            cy: shadowY,
            radius: shadowRx,
            innerColor: withAlpha(mood.accentDeep, 0.22),
            outerColor: withAlpha(mood.accentDeep, 0.0)
        )
    }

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

    // Root body transform (incorporates `stageTiltDeg` so corner peek poses lean diagonally into frame!)
    let peekBob = dSin(kmPeriodicRad(t, 2.4)) * mPx(m, 4.5) * (charScale > 1.2 ? 1.0 : 0.4)
    let bodyCx = stageCx + angryWiggle * mPx(m, 2.2) - ctx.fx.rollOffset * mPx(m, 4.0)
    let bodyCy = stageCy + (ayWaist - 0.52) * rigH - breath * mPx(m, 2.0) - peekBob + shiftArcHop - angryStomp * mPx(m, 9.5)
    let bodySx = 1.0 - 0.011 * breath - shiftSquash + 0.024 * angryStomp
    let bodySy = 1.0 + 0.015 * breath + shiftSquash - 0.020 * angryStomp
    let bodyRot = stageTiltDeg + sway * (1.0 + 1.2 * speedFrac) * (1.0 - 0.5 * angry) + angryWiggle * 1.8 - ctx.fx.rollOffset * 2.0

    // 1. Articulated Devil Tail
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

    // 3. Articulated Cute Paws (normal gears) <-> Clenched Pumping Angry Fists (Nitro!)
    let armLPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axArmL, ayArm, rigW, rigH)
    let armRPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axArmR, ayArm, rigW, rigH)

    if angry < 0.96 {
        let waveWave = dSin(kmPeriodicRad(t, 2.0)) * (4.2 + 4.0 * speedFrac)
        let shiftFlap = activeShiftT < 1.0 ? (22.0 * dSin(activeShiftT * DASH_PI)) : 0.0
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
        let pumpL = dSin(t * 14.0) * 6.8 * angry
        let pumpR = -dSin(t * 14.0 + 0.45) * 6.8 * angry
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

    // 4. Exact Neck Joint -> Head / Hood Kinematics
    let neckPt = kmChildJoint(bodyCx, bodyCy, axWaist, ayWaist, bodyRot, bodySx, bodySy, axNeck, ayNeck, rigW, rigH)
    let calmHeadTilt = gKuromiBus.headTiltSmooth + delayed * 1.6 + sway * 1.0
    let shiftHeadNod = activeShiftT < 1.0 ? (-5.5 * dSin(activeShiftT * DASH_PI)) : 0.0
    let headRot = bodyRot + calmHeadTilt * (1.0 - angry) + shiftHeadNod + angryWiggle * 2.0

    // 5. Independent Left & Right Pointed Jester Ears
    let earLPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axEarL, ayEar, rigW, rigH)
    let earRPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axEarR, ayEar, rigW, rigH)
    let earFlutter = dSin(gKuromiBus.earPhase) * (1.1 + 1.5 * speedFrac + 2.0 * angry)
    let shiftPerk = activeShiftT < 1.0 ? (9.0 * dSin(activeShiftT * DASH_PI)) : 0.0
    let earBase = gKuromiBus.earTiltSmooth * (1.0 - angry) + shiftPerk + angry * 4.2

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

    // 8. Candy-Striped Girly Ribbon Bow on Left Ear
    if angry < 0.95 {
        let bowPt = kmChildJoint(neckPt.x, neckPt.y, axNeck, ayNeck, headRot, 1.0, 1.0, axBow, ayBow, rigW, rigH)
        let bowFlutter = dSin(kmPeriodicRad(t, 2.4)) * 2.2 + shiftPerk * 0.45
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
        let throb = 0.92 + 0.22 * (0.5 + 0.5 * dSin(t * 11.0))
        let markSz = 84.0 * sc * throb
        canvas.drawImage(
            name: "kuromi_anger_mark",
            cx: angerPt.x,
            cy: angerPt.y,
            width: markSz,
            height: markSz,
            anchorX: 0.5,
            anchorY: 0.5,
            rotationDeg: headRot + dSin(t * 11.0) * 4.5,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: dClamp(angry * 1.3, 0.0, 1.0),
            additive: false
        )
    }

    // 10. Per-Mood Floating Character Emotes (`z Z ♡` in A, `♪ ✿` in E/D, `✦ ♥` in X1/X2)!
    if angry < 0.2 && activeShiftT >= 0.65 {
        if mood.active.key == "A" {
            for b in 0..<3 {
                let cyc = dRem(t * 0.45 + toDouble(b) * 0.33, 1.0)
                let bx = neckPt.x + mPx(m, 56.0 + 30.0 * cyc) * dMin(1.2, charScale)
                let by = neckPt.y - mPx(m, 64.0 + 58.0 * cyc) * dMin(1.2, charScale)
                let ba = dSin(cyc * DASH_PI) * 0.88
                let txt = b == 2 ? "♡" : (b == 1 ? "Z" : "z")
                kmDrawStickerText(
                    canvas: canvas, text: txt, x: bx, y: by,
                    size: mSp(m, 15.0 + toDouble(b) * 4.5), weight: .heavy,
                    fill: withAlpha(mood.white, ba), stroke: withAlpha(mood.ink, ba * 0.85),
                    strokePct: 14.0, align: .center
                )
            }
        } else if mood.active.key == "X2" || mood.active.key == "X1" || mood.active.key == "x2" || mood.active.key == "x1" {
            for b in 0..<3 {
                let cyc = dRem(t * 0.65 + toDouble(b) * 0.33, 1.0)
                let side = (b % 2 == 0) ? 1.0 : -1.0
                let bx = neckPt.x + side * mPx(m, 72.0 + 22.0 * cyc) * dMin(1.15, charScale)
                let by = neckPt.y - mPx(m, 48.0 + 56.0 * cyc) * dMin(1.15, charScale)
                let ba = dSin(cyc * DASH_PI) * 0.88
                if mood.active.key == "X2" || mood.active.key == "x2" {
                    kmDrawHeart(canvas: canvas, cx: bx, cy: by, size: mPx(m, 7.5 + 3.5 * cyc), fill: withAlpha(mood.accent, ba), stroke: withAlpha(mood.white, ba), lineWidth: mLine(m, 1.6))
                } else {
                    kmDrawSparkle4(canvas: canvas, cx: bx, cy: by, rx: mPx(m, 8.5), ry: mPx(m, 10.5), color: withAlpha(rgba(255.0, 214.0, 102.0), ba))
                }
            }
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

    let pillW = mPx(m, angry > 0.4 ? 182.0 : 162.0)
    let pillH = mPx(m, 30.0)
    let shiftPop = gKuromiBus.fxShiftTimer < 0.45 ? dSin((gKuromiBus.fxShiftTimer / 0.45) * DASH_PI) : mood.shiftPulse
    let popScale = 1.0 + 0.11 * shiftPop
    let scaledW = pillW * popScale
    let scaledH = pillH * popScale
    let scaledRect = DashRect(x: cx - scaledW * 0.5, y: topY - (scaledH - pillH) * 0.5, width: scaledW, height: scaledH)

    kmFillRoundedShape(
        canvas: canvas,
        rect: scaledRect,
        radius: scaledH * 0.5,
        fill: angry > 0.45 ? mood.ink : rgba(255.0, 255.0, 255.0, 0.88),
        stroke: angry > 0.45 ? mood.white : mood.accent,
        lineWidth: mLine(m, 2.2)
    )

    // Sparkling star glints on pill corners during gear shift or Nitro!
    if shiftPop > 0.12 || angry > 0.45 {
        let glintA = dMax(shiftPop, angry * 0.85)
        kmDrawSparkle4(canvas: canvas, cx: scaledRect.minX - mPx(m, 5.0), cy: scaledRect.midY, rx: mPx(m, 6.5), ry: mPx(m, 7.5), color: withAlpha(mood.white, glintA))
        kmDrawSparkle4(canvas: canvas, cx: scaledRect.maxX + mPx(m, 5.0), cy: scaledRect.midY, rx: mPx(m, 6.5), ry: mPx(m, 7.5), color: withAlpha(mood.white, glintA))
    }

    let badgeTxt: String
    if angry > 0.45 {
        badgeTxt = "暴走氮气冲刺!"
    } else if gearOn && !activeLab.isEmpty {
        badgeTxt = "\(activeLab) · \(mood.active.badgeTitle)"
    } else {
        badgeTxt = mood.active.badgeTitle
    }

    let iconX = scaledRect.minX + mPx(m, 17.0)
    let iconY = scaledRect.midY
    if angry > 0.45 {
        kmDrawAngerVein(
            canvas: canvas,
            cx: iconX,
            cy: iconY,
            radius: mPx(m, 7.4),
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

    // Complete Standard Ninebot / Dz110P Mk2 Gear Charm Ladder (0px hidden when no real gear data!)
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
                let chipR = mPx(m, 11.8 + 2.4 * shiftPop)
                canvas.fillCircle(cx: gx, cy: railY, radius: chipR, color: withAlpha(mood.ink, 0.94 * alphaG))
                canvas.drawArc(
                    cx: gx, cy: railY, radius: chipR,
                    startDeg: 0.0, endDeg: 360.0,
                    color: withAlpha(mood.accent, alphaG),
                    lineWidth: mLine(m, 2.2),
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
                canvas.fillCircle(cx: gx, cy: railY, radius: mPx(m, 8.8), color: rgba(255.0, 255.0, 255.0, 0.60 * alphaG))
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
    let t = gKuromiBus.animTime
    let speedText = dashboardSpeedText(ctx.s)
    let maxScale = dMax(25.0, ctx.s.maxScaleKmh)
    let speedFrac = dClamp(ctx.s.speedKmh / maxScale, 0.0, 1.0)

    // Turbo pulse scale when Nitro is active!
    let turboPulse = angry * (0.5 + 0.5 * dSin(t * 13.0))
    let ringR = mPx(m, (compact ? 64.0 : 96.0) + 3.5 * turboPulse)
    canvas.drawRadialGlow(
        cx: cx,
        cy: cy,
        radius: ringR * (1.20 + 0.14 * angry),
        innerColor: rgba(255.0, 255.0, 255.0, 0.66),
        outerColor: rgba(255.0, 255.0, 255.0, 0.0)
    )

    let startDeg = 145.0
    let sweepDeg = 250.0
    let trackW = mLine(m, compact ? 6.8 : 9.6)

    canvas.drawArc(
        cx: cx,
        cy: cy,
        radius: ringR,
        startDeg: startDeg,
        endDeg: startDeg + sweepDeg,
        color: rgba(255.0, 255.0, 255.0, 0.70),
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
            color: angry > 0.45 ? mood.accent : mood.accent,
            lineWidth: trackW + mLine(m, 1.8 * angry),
            cap: .round
        )
        let tipRad = activeEnd * DASH_PI / 180.0
        let tipX = cx + dCos(tipRad) * ringR
        let tipY = cy + dSin(tipRad) * ringR
        kmDrawHeart(
            canvas: canvas,
            cx: tipX,
            cy: tipY,
            size: mPx(m, (compact ? 6.6 : 9.4) + 2.0 * turboPulse),
            fill: angry > 0.45 ? mood.white : mood.white,
            stroke: mood.ink,
            lineWidth: mLine(m, 2.0)
        )
    }

    let digitCount = strLen(speedText)
    let basePt = compact ? (digitCount >= 3 ? 62.0 : 74.0) : (digitCount >= 3 ? 98.0 : 116.0)
    let speedPt = mSp(m, basePt * (1.0 + 0.04 * turboPulse))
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
        glow: withAlpha(mood.accent, 0.48 + 0.32 * angry)
    )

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

    kmFillRoundedShape(
        canvas: canvas,
        rect: barRect,
        radius: barH * 0.5,
        fill: rgba(255.0, 255.0, 255.0, 0.76),
        stroke: withAlpha(mood.ink, 0.24),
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
            fill: mood.angryMix > 0.45 ? mood.accent : mood.accent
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

    kmDrawHeart(
        canvas: canvas,
        cx: cx,
        cy: y + barH * 0.5,
        size: mPx(m, 6.2),
        fill: isRegen ? rgba(58.0, 204.0, 168.0) : mood.accent,
        stroke: mood.white,
        lineWidth: mLine(m, 1.8)
    )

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

// MARK: - Airy Frameless Bottom Wallpaper Ribbon Dock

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

    // Translucent marshmallow ribbon wash so bottom dock stays crystal-clear even when Kuromi peeks from bottom corners!
    let washH = mPx(m, 46.0)
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: H - washH, width: W, height: washH),
        x1: 0.0, y1: H - washH, x2: 0.0, y2: H,
        colors: [rgba(255.0, 255.0, 255.0, 0.0), rgba(255.0, 246.0, 251.0, 0.80)]
    )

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

    // Smoothly blend from the current gear's dynamic camera shot <-> Navigation companion spot!
    let navKuromiCx = hasTopLeftKeepout ? (W * 0.42) : (hasTopRightKeepout ? (W * 0.625) : (W * 0.66))
    let navKuromiCy = hasTopRightKeepout ? (H * 0.625) : (H * 0.535)
    let navScale = hasTopRightKeepout ? 0.70 : 0.82

    let kuromiCx = dLerp(gKuromiBus.stageCxSmooth, navKuromiCx, navMix)
    let kuromiCy = dLerp(gKuromiBus.stageCySmooth, navKuromiCy, navMix)
    let kuromiScale = dLerp(gKuromiBus.stageScaleSmooth, navScale, navMix)
    let kuromiTilt = dLerp(gKuromiBus.stageTiltSmooth, 0.0, navMix)

    // 1. Full-bleed Dreamy Kawaii Wallpaper + Magic Circle + Shift FX + Companions + Live2D Kuromi
    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))
    kmDrawWallpaperBackdrop(
        canvas: canvas,
        ctx: ctx,
        mood: mood,
        kuromiCx: kuromiCx,
        kuromiCy: kuromiCy,
        kuromiScale: kuromiScale
    )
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
        charScale: kuromiScale,
        stageTiltDeg: kuromiTilt
    )
    canvas.restore()

    // 2. All Readable HUD Digits, Gauges, Gear Ladder, Dock & Navigation strictly inside Keepout-Safe Canvas!
    canvas.save()
    canvas.clipOutKeepouts()

    let safeTop = dMax(mPx(m, 14.0), ctx.screen.topInset + mPx(m, 8.0))
    let safeBot = H - mPx(m, 48.0)

    // A) Pluggable Rounded Diary-Style Amap Navigation Viewport
    if navMix > 0.01 {
        let navW = hasTopRightKeepout ? (W * 0.485) : (W * 0.50)
        let navX = hasTopLeftKeepout ? (W - navW - mPx(m, 16.0)) : dMax(mPx(m, 16.0), ctx.screen.leftInset + mPx(m, 10.0))
        let navRect = DashRect(x: navX, y: safeTop + mPx(m, 2.0), width: navW, height: dMax(mPx(m, 120.0), safeBot - safeTop - mPx(m, 6.0)))
        let slideX = (1.0 - navMix) * (hasTopLeftKeepout ? mPx(m, 42.0) : -mPx(m, 42.0))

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

    // B) Choreographed Sticker HUD (glides smoothly left <-> center-right to counter-balance Kuromi's camera shot!)
    if navMix < 0.98 {
        let cruiseAlpha = 1.0 - navMix
        if cruiseAlpha > 0.45 {
            let hudCx = gKuromiBus.hudCxSmooth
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

// MARK: - High-Speed 3D Warp Rush Angry Kuromi Nitro Effect (`drawKuromiNitro`)
// Delivers intense anime hyper-acceleration speed lines, expanding sonic shockwaves,
// and 3D perspective flying `💢` / heart / sparkle comets!

public func drawKuromiNitro(
    canvas: DashCanvas,
    ctx: NitroEffectContext
) {
    let W = ctx.screen.width
    let H = ctx.screen.height
    let m = ctx.metrics
    let u = m.geomScale
    let activeMix = dClamp(dMax(ctx.fx.activeMix, ctx.fx.takeoverMix), 0.0, 1.0)
    let strobeMix = dClamp(ctx.fx.strobeMix, 0.0, 1.0)
    if activeMix <= 0.01 && strobeMix <= 0.01 {
        return
    }

    // Continuous monotonic Nitro clock (`effectTime`) for zero-snap high-speed warp streaming!
    let t = ctx.fx.didSnap ? 0.72 : ctx.fx.effectTime
    let spdFactor = dClamp(1.05 + 0.35 * ctx.fx.smoothedIntensity, 1.0, 1.45)

    // Focal vanishing point centered right behind Angry Kuromi's power burst!
    let navMix = dClamp(ctx.reactiveFX.navMix, 0.0, 1.0)
    let hasTopRight = ctx.screen.floatingAnchor == .topRight
    let hasTopLeft = ctx.screen.floatingAnchor == .topLeft
    let baseFocalX = hasTopRight ? (W * 0.525) : (hasTopLeft ? (W * 0.475) : (W * 0.60))
    let cx = dLerp(baseFocalX, W * 0.63, navMix)
    let cy = dLerp(H * 0.46, H * 0.58, navMix)

    let hotRose = rgba(236.0, 38.0, 102.0)
    let berryMagenta = rgba(255.0, 74.0, 138.0)
    let sakuraGold = rgba(255.0, 224.0, 122.0)
    let ink = rgba(36.0, 24.0, 38.0)
    let white = rgba(255.0, 255.0, 255.0)

    // Optional support for Prism rainbow mode if rider selected Rainbow Prism in Nitro settings!
    let isPrism = ctx.scheme.isPrism
    let hBase = dRem(t * 0.45, 1.0)
    let primaryRay = isPrism ? nitroPrismColor(hueTurn: hBase, sat: 0.78, bri: 1.0) : hotRose
    let secondaryRay = isPrism ? nitroPrismColor(hueTurn: hBase + 0.25, sat: 0.65, bri: 1.0) : berryMagenta

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))

    // 1. Ignition Super-Pop Radial Flash
    if ctx.fx.ignitionFlash > 0.02 {
        canvas.drawRadialGlow(
            cx: cx,
            cy: cy,
            radius: dMax(W, H) * 0.75,
            innerColor: rgba(255.0, 245.0, 250.0, ctx.fx.ignitionFlash * 0.58),
            outerColor: withAlpha(hotRose, 0.0)
        )
    }

    // 2. Energetic Side Turbo Edge Aura (supports both Stage-1 Pre-Strobe & Full Rush!)
    let strobeWave = 0.35 + 0.65 * (0.5 + 0.5 * dSin(t * DASH_PI * 2.0 * 3.2))
    let rushWave = 0.72 + 0.28 * (0.5 + 0.5 * dSin(t * DASH_PI * 2.0 * 2.2))
    let edgeStrength = dClamp(strobeMix * strobeWave * 0.88 + activeMix * rushWave * 0.82, 0.0, 1.0)
    if edgeStrength > 0.02 {
        let bandW = mPx(m, 84.0)
        let bandH = mPx(m, 52.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: bandW, height: H),
            x1: 0.0, y1: 0.0, x2: bandW, y2: 0.0,
            colors: [withAlpha(primaryRay, 0.38 * edgeStrength), withAlpha(primaryRay, 0.0)]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: W - bandW, y: 0.0, width: bandW, height: H),
            x1: W, y1: 0.0, x2: W - bandW, y2: 0.0,
            colors: [withAlpha(primaryRay, 0.38 * edgeStrength), withAlpha(primaryRay, 0.0)]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: bandH),
            x1: 0.0, y1: 0.0, x2: 0.0, y2: bandH,
            colors: [withAlpha(secondaryRay, 0.30 * edgeStrength), withAlpha(secondaryRay, 0.0)]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: H - bandH, width: W, height: bandH),
            x1: 0.0, y1: H, x2: 0.0, y2: H - bandH,
            colors: [withAlpha(secondaryRay, 0.30 * edgeStrength), withAlpha(secondaryRay, 0.0)]
        )
    }

    if activeMix > 0.02 {
        let maxR = dMax(W, H) * 0.84

        // 3. Three High-Velocity Outward-Blasting Sonic Shockwave Rings!
        for ringIdx in 0..<3 {
            let pRaw = dRem(t * 1.48 * spdFactor + toDouble(ringIdx) * 0.3333, 1.0)
            let p = pRaw < 0.0 ? pRaw + 1.0 : pRaw
            let pAccel = p * kmSqrt(p)
            let ringR = mPx(m, 92.0) + maxR * 0.88 * pAccel
            let ringA = dSin(p * DASH_PI) * (1.0 - p * 0.35) * 0.48 * activeMix
            if ringA > 0.02 {
                canvas.drawArc(
                    cx: cx,
                    cy: cy,
                    radius: ringR,
                    startDeg: 0.0,
                    endDeg: 360.0,
                    color: withAlpha(ringIdx % 2 == 0 ? white : primaryRay, ringA),
                    lineWidth: mLine(m, (2.2 + 4.2 * p) * (1.0 - p * 0.3)),
                    cap: .round
                )
            }
        }

        // 4. 52 High-Speed 3D Perspective Streaming Anime Speed Streaks!
        //    Rays accelerate exponentially from behind Kuromi outward past all 4 screen edges (`2.1..3.6 cycles/s`!)
        let rayCount = 52
        for i in 0..<rayCount {
            let baseAng = (toDouble(i) / toDouble(rayCount)) * DASH_PI * 2.0 + 0.05
            let cosA = dCos(baseAng)
            let sinA = dSin(baseAng)
            let seed = hashUnit(i, 61)
            let rate = (2.15 + seed * 1.55) * spdFactor
            let pRaw = dRem(t * rate + seed, 1.0)
            let pNorm = pRaw < 0.0 ? pRaw + 1.0 : pRaw
            let pCurve = pNorm * kmSqrt(pNorm)

            // Start outside `0.22 * maxR` so Kuromi's angry face stays clear while rays blast right around her ears!
            let r0 = maxR * dLerp(0.22, 0.94, pCurve)
            let streakLen = maxR * (0.18 + 0.34 * pCurve) * spdFactor
            let r1 = r0 + streakLen

            let x0 = cx + cosA * r0
            let y0 = cy + sinA * r0 * 0.86
            let x1 = cx + cosA * r1
            let y1 = cy + sinA * r1 * 0.86

            let fade = dSin(pNorm * DASH_PI) * activeMix
            if fade < 0.03 {
                continue
            }

            let perpW = (1.8 + 5.6 * pCurve) * u
            let nx = -sinA * perpW
            let ny = cosA * perpW
            let spike = DashPath()
            spike.moveTo(x0, y0)
            spike.lineTo(x1 + nx, y1 + ny)
            spike.lineTo(x1 - nx, y1 - ny)
            spike.close()

            let rayCol: DashColor
            if i % 3 == 0 {
                rayCol = withAlpha(white, dMin(0.95, fade * 0.90))
            } else if i % 3 == 1 {
                rayCol = withAlpha(primaryRay, dMin(0.92, fade * 0.82))
            } else if i % 5 == 0 {
                rayCol = withAlpha(sakuraGold, dMin(0.92, fade * 0.85))
            } else {
                rayCol = withAlpha(secondaryRay, dMin(0.88, fade * 0.74))
            }
            canvas.fillPath(path: spike, color: rayCol)
        }

        // 5. 20 Flying 3D Perspective Kawaii Comets (`💢` Anger Veins, Hearts `♥` & Star Sparks `✦` with Motion-Blur Tails!)
        let cometCount = 20
        for k in 0..<cometCount {
            let seedA = hashUnit(k, 83)
            let seedP = hashUnit(k, 107)
            let ang = (toDouble(k) / toDouble(cometCount)) * DASH_PI * 2.0 + (seedA - 0.5) * 0.22
            let cosA = dCos(ang)
            let sinA = dSin(ang)
            let rate = (1.15 + 0.85 * hashUnit(k, 127)) * spdFactor
            let pRaw = dRem(t * rate + seedP, 1.0)
            let pNorm = pRaw < 0.0 ? pRaw + 1.0 : pRaw
            let pCurve = pNorm * kmSqrt(pNorm)

            let dist = maxR * dLerp(0.30, 1.04, pCurve)
            let px = cx + cosA * dist
            let py = cy + sinA * dist * 0.86
            let tailDist = dMax(maxR * 0.24, dist - maxR * (0.09 + 0.16 * pCurve))
            let tx = cx + cosA * tailDist
            let ty = cy + sinA * tailDist * 0.86

            let alpha = dSin(pNorm * DASH_PI) * activeMix
            if alpha < 0.05 {
                continue
            }

            let perspScale = 0.52 + 0.96 * pCurve
            let cometTailCol = (k % 2 == 0) ? white : primaryRay

            // Motion-blur comet tail behind each flying emblem!
            canvas.drawLine(
                x1: tx, y1: ty,
                x2: px, y2: py,
                color: withAlpha(cometTailCol, alpha * 0.52),
                width: mLine(m, (2.2 + 3.4 * pCurve)),
                cap: .round
            )

            if k % 3 == 0 {
                kmDrawAngerVein(
                    canvas: canvas,
                    cx: px,
                    cy: py,
                    radius: mPx(m, 14.5 * perspScale),
                    rotDeg: 18.0 + toDouble(k * 23) + pNorm * 55.0,
                    color: withAlpha(white, dMin(0.96, alpha * 1.1)),
                    outline: withAlpha(ink, alpha * 0.62),
                    lineWidth: mLine(m, 2.8 * perspScale)
                )
            } else if k % 3 == 1 {
                kmDrawHeart(
                    canvas: canvas,
                    cx: px,
                    cy: py,
                    size: mPx(m, 10.0 * perspScale),
                    fill: withAlpha(primaryRay, dMin(0.95, alpha * 1.05)),
                    stroke: withAlpha(white, dMin(0.95, alpha * 1.05)),
                    lineWidth: mLine(m, 2.0)
                )
            } else {
                kmDrawSparkle4(
                    canvas: canvas,
                    cx: px,
                    cy: py,
                    rx: mPx(m, 10.5 * perspScale),
                    ry: mPx(m, 12.5 * perspScale),
                    color: withAlpha(k % 2 == 0 ? sakuraGold : white, dMin(0.98, alpha * 1.1))
                )
            }
        }
    }

    canvas.restore()
}
