# Vael infantry redraw

Mode: built-in imagegen, transparent PNG, referenced original enemy6 for role and enemy4 for rendering style.

Final sheet: `art/sprites/sheets/enemy6_complete_redraw.png`

Runtime frames: `art/sprites/enemy6/enemy6_{idle,walk,attack,hurt,death}_{1..4}.png`

Offline packer: `tools/pack_enemy6.gd`. All poses share one scale and a common foot baseline. This replaces the old cartoon enemy6 frames, including the old death strip. Portrait crop and anchors are updated for the new canvas.

## Prompt

undefined

## Walk refinement
Final walk source: `art/sprites/sheets/enemy6_walk_redraw.png`, packed over the complete sheet's walk row.

Built-in imagegen prompt:
Create ONLY a 4-column 1-row WALK animation strip of the exact same detailed red-tabard steel-armored spearman from reference. True transparent background, full body spear fits each cell, face RIGHT. Keep helmet, head, torso and spear pose consistent and at identical vertical height. CRITICAL DISTINCT LEG POSES: frame1 the NEAR leg (bright shin armor, attached to visible near hip) stretches FORWARD TO THE RIGHT, FAR dark leg stretches BACK LEFT. frame2 near bright foot returns beneath hip and far foot passes. frame3 the NEAR BRIGHT leg stretches BACK TO THE LEFT, FAR dark leg stretches FORWARD RIGHT. Frame3 near shin MUST visibly lean left/back, opposite frame1. frame4 near bright knee bends and lifts forward under hip, far leg planted. Show both legs in each frame, logical alternating step loop. No jumping, no turning, no mirroring whole figure. Four visibly distinct leg poses, stable upper body. Clean transparent gutters, no floor shadows, no labels.
