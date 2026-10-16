# 015: Sorted balls leave a light drawing that becomes the win screen image

Status: approved, 2026-10-16

## Context
The win screen had no image of its own, and store screenshots needed a hook no other sort game has.
Fable 5.1 proposed light trails; Claude agreed.

## Options considered
1. No trails. Clean belt, generic win screen.
2. Trails that fade after a few seconds. Pretty, but nothing to show at the end.
3. Permanent trails on an inner lane, shown as the hero image on the win screen.

## Choice
Option 3.

## Reason
Every level ends with a unique picture of how it was played, which makes wins feel personal and shareable.
The drawing uses only ball colours, so it stays within Minimal Ink.

## Consequences
Trail segments are stored per level and redrawn on the win screen at a smaller scale.
Many sorts on one path brighten it, which needs a cap on line opacity.
