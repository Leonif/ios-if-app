# DesignSystem - notes for agents

Why the tokens, type and shared controls are the way they are. Values come from the design handoff; read the section of a file before editing it, and an edit that changes or cancels a point below updates the point in the same commit.

## Color+Hex.swift

- `Color.init(hex:)` — `#RRGGBB` or `#RRGGBBAA`, with or without the leading `#`; used by the design tokens and the phase-derived colours.
- `Color.whiteAlpha(_:)` — the handoff's `rgba(255,255,255,a)` tokens.
- `Color.mix(_:_:)` — linear RGB interpolation toward `other` by `t` (0...1); matches the handoff's `mix(a,b,t)`, which the phase-reactive background and the next-phase chip are specified in.

## LabeledActionRow.swift

- `LabeledActionRow` — shared label and caption geometry for actions in the plan editor and the history. The caller owns its button, background, state and trailing affordance.

## PressableButtonStyle.swift

- `PressableButtonStyle` — the iOS replacement for the handoff's HTML hover affordance: depress on press only, ~0.97 scale plus a slight dim, 0.13s ease-out.

## ThemeTokens.swift

- `ThemeTokens` — design tokens for the two themes, Light "Mist" and Dark "Immersive", transcribed from the handoff. Resolved from the environment colour scheme: `ThemeTokens.resolve(colorScheme)`. `accent` / `deep` / `primaryButtonBg` are the single brand green, same role in both themes.
- `ThemeTokens.surfaceQuiet` — the quiet fill: the material the handoff gives to "this has weight, and it is not an action". A rank of its own rather than a reuse of `secBg` or `iconCircle`: those are white-on-white and a green wash, and neither carries `ink` at the contrast this rank owes. The Pro control in the header uses it, and the reversible-action surfaces of the consequence sheets are meant to be drawn on it too, which is why it is a token and not a colour spelled out inside one view.
- `ThemeTokens.surfaceQuietLine` — the hairline that keeps a control on `surfaceQuiet` from dissolving into the sheet behind it. Its own value rather than `surfaceLine`: the quiet fill sits almost on top of the sheet colour, so the edge it needs is lighter than the one a card draws against the app background, and reusing the card's would redraw a button as a panel.
- `ThemeTokens.buttonShadow` — the primary button's drop shadow: the button background at 0.32 (light) / 0.45 (dark).
- `ThemeTokens.phaseBackground(_:)` — the screen background tinted by the current phase colour, per the handoff: light PALE = `mix(phase, white, 0.86)`, dark DGLOW = `mix(phase, base, 0.80)`.
- `ThemeTokens.eatingWindowBackground` — the open eating window is a pause between fasts, not a stage of one: the phase timeline is deliberately absent from this state, so a phase-derived tint would contradict it; neutral green instead. Its own value rather than a reuse of `historyBackground` — two different things that land on the same green.
- `ThemeTokens.historyBackground` — the timer's phase-tint treatment in neutral green: history has no active phase to react to.
- `ThemeTokens.historyPhaseLabel(_:)` — the phase name under a record's plan pill: the phase colour pulled toward the text colour so it reads as a label, not as a second accent.
- `ThemeTokens.scaleTickMajor` — hour and day ticks on the last-meal ribbon, the ones the eye counts by; `scaleTickMinor` are the ordinary snap-step ticks.
- `ThemeTokens.scaleTickDayBreak` — the midnight rule: the only calendar mark on an otherwise relative scale.
- `ThemeTokens.chipSelectedBorder` — fill, border weight and text colour change together so the selection survives colour blindness.
- `ThemeTokens.chip(for:)` — the next-phase chip colours (dot / text / background / border), derived from the named phase colour.

## Typography.swift

- `Typography.timerNumerals` — timer numerals must be tabular: apply `.monospacedDigit()` at the call site.
- `Typography.timerSeconds` — the dimmed `:SS` suffix beside the elapsed H:MM.
- `Typography.timerNumeralsSize` / `.timerSecondsSize` — the point sizes behind the two fonts, named because the one-column timer scales them with a fitted ring; a scale written against copies of the numbers would keep compiling after the token moved.
- `Typography.completeNumeralsSize` — the same, for the complete state's numerals (`RingCenterComplete.scale`).
- `Typography.statOverline` — uppercase, with tracking .13em applied at the call site (`overlineTracking`).

## Font+Typography.swift

- `Font.bricolage(_:_:)` — Bricolage Grotesque, the display family: timer numerals, titles, big headings (handoff weight 600). Both bundled families are variable fonts loaded by family name, with the weight selected through `.weight()`.
- `Font.hanken(_:_:)` — Hanken Grotesk, everything else: body, labels, buttons, stats (weights 400/500/600/700).

## View+Tracking.swift

- `OverlineTracking` — letter-spacing for the uppercase overline labels, suppressed in right-to-left (Arabic) layouts, where positive tracking breaks the connected cursive script and words read as disjointed letters, and in Korean, where 1.92pt at 12pt is 0.16em against a word space of 0.263em — enough of the gap that the eye reads syllable blocks as separate words.
- `DisplayTracking` — negative letter-spacing on display type, suppressed in Arabic, where tightening pulls a connected script apart, and in Korean, where it closes the gap between a syllable's 받침 and the stem of the next one until the two read as one block.
- `View.displayTracking(_:_:)` — `em`-relative tracking for display type, e.g. `displayTracking(25, -0.015)`.

## ContentLayout.swift

- `ContentLayout.maxWidth` — 440pt, the width of the widest portrait iPhone, the one cap on how wide content gets: the main screens' content, the floating cards and the bottom sheets all stop at it. No phone in portrait reaches it, so on a phone nothing changes. It bites only where the window is wider than a phone, as on iPhone Duo opened: there a full-width layout turns a button into an 800pt slab and a line of text into one the eye cannot follow back. The value is the phone width rather than a reading measure: anything narrower would change the large iPhones. Backgrounds and scrims are not content and stay full width.
- `ContentLayout.sheetCornerRadius` — 28pt, the corner of every bottom sheet, applied to all four corners: the bottom pair sits under the display's own rounded corners on a phone and only shows where the card floats.

## View+ContentWidth.swift

- `View.contentWidth()` — caps a block at `maxWidth` and centres it in whatever width it is offered. Applied to the content block inside a scroll view, not to the scroll view: a capped scroll view leaves dead margins a finger cannot scroll from. No safe-area inset is read; centring in the offered width is centring in the safe area, because that is what the framework offers.

## WideLayout.swift

- `WideLayout` — the two-column layout of a wide window (iPhone Duo half-open and open). Built only at `threshold` and above: below it the initializer fails and the app lays out as a phone, pixel for pixel.
- `WideLayout.threshold` — 800pt of safe-area width. Real widths are discrete (portrait iPhones up to 440, Duo closed 466, Duo opened ~951 less the status bar strip), and 800 splits them with room to spare instead of hanging on the exact width of the strip. No hysteresis: nothing sits near the line.
- `WideLayout.applies(toSafeWidth:)` — the one test against the threshold (invariant 12).
- `WideLayout.init(safeWidth:insets:)` — columns `min(440, floor(W/2 - S - 24 - 4))`, the 28pt gap holding the fold line `W/2`, 24pt to the status bar strip (the side with the larger inset), the rest on the far side (`design-handoff/duo-layout/spec.md`). The strip side is read from the insets, never assumed: in ar the leading side is the strip side, and leading/trailing paddings then mirror the layout correctly with no left/right in the code.
- `WideLayout.timerSideWidth` — from the window's leading edge to the end of the timer column: the area the offer's illustration covers.

## ColumnFrame.swift

- `ColumnFrame` — a column's width and its leading offset in the window's safe area, the one thing a floating card needs to sit in "its" column.

## WideMetrics.swift

- `WideMetrics` — the wide layout's numbers from `design-handoff/duo-layout/spec.md`: ring 248 (220 at xxLarge) to the outer edge of the stroke, as the handoff measures it — `PhaseRing.diameter` is the stroke's centre line, so the value passed is 10pt less, and the content top drops by half a stroke so the outer edge lands on 72; numerals 58/26 (52/23), eating disk 248 with 44pt numerals, the complete strip, the header centre line 38 shared with the History title, ring top 72. The start button follows the mock's 0.53 of the ring.
- `WideMetrics.isLarge(_:)` — xxLarge is the app's Dynamic Type ceiling, so "large" means the ceiling.

## EnvironmentValues+HistoryIsBeside.swift

- `EnvironmentValues.historyIsBeside` — true in the wide layout, where History is a column next to the timer. The doors into it (streak badge, "Saved to your history", "Last fast") drop their forward chevron there: there is no screen to go forward to, the tap focuses the column. An environment value rather than a parameter because the doors sit three components deep in header and footer cards that otherwise know nothing about the layout.

## View+FloatingColumnCard.swift

- `View.columnPlacement(_:bottomInset:)` — puts a card in its column: column width, leading offset, 28pt off the window bottom. Used alone by the cards that draw their own chrome (plan editor, last meal, end fast).
- `View.floatingColumnCard(_:theme:bottomInset:)` — every bottom card of the timer and History in the wide layout (owner, 27.11.2026, first for Reset / Delete, then for all of them): a card the width of the column it came from, 28pt off the window bottom, all corners 28, padding 24/20/20, shadow `0 16 44 rgba(40,40,30,.18)` (owner, 27.11.2026). Reset sits in the timer column, Delete in the History column, so the question appears next to what it is about.

## ThemeTokens+ColumnScrim.swift

- `ThemeTokens.columnScrim` — the wide layout's window scrim, `rgba(32,30,26,.32)` from the handoff. The handoff has no dark value; dark keeps the phone sheets' black 0.5.
