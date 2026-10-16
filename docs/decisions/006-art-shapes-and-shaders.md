# 006: Gameplay visuals are built from shapes and shaders

Status: approved, 2026-10-16

## Context
The game needs polished visuals without an artist.

## Options considered
1. Sprite art from AI generators. Fast concepts, but frame consistency needs manual cleanup.
2. Vector shapes, shaders and particles in Godot. Sharp at every resolution and fully tunable in code.

## Choice
Option 2 for all gameplay visuals. Gemini image generation is used for map backgrounds, the icon and store art.

## Reason
Gameplay readability and animation quality matter more than illustration.
Shapes and shaders can be tuned in code, which suits the juice-first quality bar.

## Consequences
The look is minimalist and neon. Skins are shader variations, so they are cheap to add.
