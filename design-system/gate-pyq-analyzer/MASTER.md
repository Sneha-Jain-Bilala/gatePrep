# Design System: GATE PYQ Analyzer

Generated via `ui-ux-pro-max` (`--design-system -p "GATE PYQ Analyzer" --density 6`) with strict **Light Theme Only (No Dark Theme)** constraint.

## Pattern & Style
- **Style:** Minimalism & Swiss Style (clean, spacious, grid-based, high contrast, geometric hierarchy)
- **Layout Pattern:** Hero + Features + CTA (Auth), Responsive Swiss Grid & Split-Pane CBT Workspace (App)
- **Density:** 6/10 (Standard academic dashboard rhythm, 8dp spacing grid)

## Color Tokens (Light Theme Only)
| Role | Hex | Usage |
|------|-----|-------|
| Primary | `#1E3A8A` | Primary actions, active brand mark, academic headings |
| On Primary | `#FFFFFF` | Text/icons on primary fills |
| Secondary | `#3B82F6` | Interactive focus, selected option borders, progress highlights |
| Accent / AI CTA | `#7C3AED` | Groq AI explanation accents, high-priority study CTAs |
| Background | `#F8FAFC` | Base canvas |
| Card | `#FFFFFF` | Elevated content containers & question cards |
| Foreground | `#0F172A` | Primary body & title text (>= 4.5:1 contrast) |
| Primary Heading | `#1E40AF` | Section/brand display headings |
| Muted Surface | `#E9EEF5` | Subtle chips, table/code blocks, track backgrounds |
| Muted Foreground | `#475569` | Secondary labels & metadata |
| Border (Subtle) | `#E2E8F0` | Standard card dividers & borders |
| Border (Accent) | `#BFDBFE` | Highlighted info containers & active cards |
| Success | `#059669` | Verified official keys, correct answers, strong accuracy (>=75%) |
| Warning | `#D97706` | Needs review, provisional AI answers, moderate accuracy (55-74%) |
| Destructive | `#DC2626` | Incorrect answers, failed jobs, weak topics (<55%) |

## Accessibility & Flutter Rules
- Light theme only (`ThemeMode.light` enforced, no `darkTheme`).
- Touch targets >= 48dp across buttons, chips, and list actions.
- Qualitative labels (`Strong`, `Moderate`, `Weak`) paired with colors on all accuracy charts.
- `LayoutBuilder` and `Theme.of(context)` used consistently without hardcoded screen sizes.
