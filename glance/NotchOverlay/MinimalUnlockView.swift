//
//  MinimalUnlockView.swift
//  glance
//
//  Layout: [ lock ][ gap ][ video ]. For `.notch` the gap is the physical
//  cutout (nothing may be drawn there); for `.pill` it's just negative space.
//  On a hardware island it's [ lock ][ video ][ gap ] instead (`packsLeading`): the
//  cutout sits in the middle and macOS's camera glyphs take the trailing side.

import SwiftUI

struct MinimalUnlockView: View {
    let media: ScanMedia
    /// Owned by the caller (not derived from `media`) so the glyph and video can be offset from each other.
    let isUnlocked: Bool
    /// Inset from the silhouette's left/right edges. The caller adds the
    /// notch's flare allowance into this where it applies.
    let edgeInset: CGFloat
    var lockIconSize: CGFloat = NotchGeometry.minimalLockIconSize
    var mediaWidth: CGFloat = NotchGeometry.minimalMediaWidth
    var mediaVerticalInset: CGFloat = NotchGeometry.minimalMediaVerticalInset
    /// Applied to the video only; defaults to identity so most callers can ignore it.
    var pulseScale: CGFloat = 1
    var pulseOpacity: Double = 1
    /// Packs the lock and video together on the leading side instead of splitting them
    /// across the panel — see the file header.
    var packsLeading: Bool = false
    /// Gap between the lock and video when `packsLeading`.
    var itemSpacing: CGFloat = 0

    var body: some View {
        HStack(spacing: 0) {
            lockGlyph
            if packsLeading {
                video
                    .padding(.leading, itemSpacing)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                video
            }
        }
        .padding(.horizontal, edgeInset)
    }

    private var lockGlyph: some View {
        Image(systemName: isUnlocked ? "lock.open.fill" : "lock.fill")
            .font(.system(size: lockIconSize, weight: .semibold))
            .foregroundStyle(GlanceTheme.textPrimary)
            // The explicit `.animation` below is required: the phase change that flips
            // `isUnlocked` isn't itself wrapped in an animation transaction.
            .contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))
            .animation(
                .smooth(duration: NotchGeometry.minimalLockAnimationDuration),
                value: isUnlocked
            )
            // Packed, the glyph only needs its own width; split, it shares the video's
            // slot width so the two sit symmetrically at either end.
            .frame(width: packsLeading ? lockIconSize + 6 : mediaWidth)
    }

    private var video: some View {
        ScanAnimationView(media: media)
            .padding(.vertical, mediaVerticalInset)
            .frame(width: mediaWidth)
            // Scoped to the video alone — the lock icon on the left
            // must stay steady while this breathes.
            .scaleEffect(pulseScale)
            .opacity(pulseOpacity)
            .padding(.trailing, 4)
    }
}
