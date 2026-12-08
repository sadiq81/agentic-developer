---
name: accessibility
description: Accessibility checklist for UI (WCAG 2.2 AA, VoiceOver/TalkBack, Dynamic Type, contrast, keyboard). Use when building or reviewing UI.
---

# Accessibility

- Every control has a meaningful label. Images either have alt text or are marked decorative.
- Text contrast is at least 4.5:1, or 3:1 for large text and UI elements.
- Text scales to the largest Dynamic Type or zoom setting without clipping.
- Touch targets are at least 44×44 pt.
- Everything can be reached and used by screen reader and keyboard, in a logical order.
- Colour is never the only signal.
- Motion respects "reduce motion".
- Forms: errors are announced, and labels are tied to their fields.
- Test with: VoiceOver and Accessibility Inspector, `performAccessibilityAudit()` in UI tests (iOS); axe and keyboard-only navigation (web)
