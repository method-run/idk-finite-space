---
id: controls
title: Controls
summary: How you fly with a controller, or with a keyboard and mouse. A controller has two layouts, and the View button changes between them.
parent: game
kind: reference
code:
  - game/scripts/controls.gd
tags: [system/game/controls]
---
# Controls

A controller has two layouts. Press View (Xbox), Create (PlayStation), or Minus (Nintendo) to change the layout. On the keyboard, press F1. The screen shows the current layout, with the button names of your controller.

## Six axes

Every motion has its own input, and both thumbs stay on the sticks. This is the default layout.

| Action | Xbox | PlayStation |
|---|---|---|
| Slide up, down, left, right | Left stick | Left stick |
| Turn and pitch | Right stick | Right stick |
| Forward | RT | R2 |
| Back | LT | L2 |
| Fire | RB | R1 |
| Fire (later: second weapon) | LB | L1 |
| Roll left, right | X, B | Square, Circle |

## Shooter

This layout is like a first-person shooter. Your right thumb stays on the aim stick when you fire.

| Action | Xbox | PlayStation |
|---|---|---|
| Move forward, back, left, right | Left stick | Left stick |
| Slide up and down | Hold LT, and push the left stick up or down | Hold L2, and push the left stick up or down |
| Turn and pitch | Right stick | Right stick |
| Roll left, right | LB, RB, or X, B | L1, R1, or Square, Circle |
| Fire | RT, or A | R2, or Cross |

## In both layouts

- Menu (Xbox), Options (PlayStation), or Plus (Nintendo) changes the level.
- D-pad up changes the view. It goes through four views in turn: curved from the cockpit, curved from behind the ship, flat from behind the ship, and flat from the cockpit. In the black hole level, it changes between the cockpit and behind the ship.
- D-pad left and right sweep the colour of your energy around the colour wheel: once around in 2 seconds.
- The sticks ignore small movements, up to 22% of their travel, so that a stick that does not quite centre does not turn the ship.
- The back paddles on an Xbox Elite or DualSense Edge controller fire.
- Push the right stick up, and the nose goes up. Set `invert_pitch` in `game/scripts/player_pilot.gd` to change this.

## Keyboard and mouse

| Action | Keys |
|---|---|
| Move forward, back, left, right | W, S, A, D |
| Slide up, down | Space, Shift |
| Turn and pitch | Mouse, or the arrow keys |
| Roll left, right | Q, E |
| Fire | Mouse button, or F |
| Change the view, as D-pad up | C |
| Colour of your energy | Z, X |
| Next level | F2 |
| Next controller layout | F1 |

Click in the window to turn with the mouse. Press Esc to free the mouse.

<details>
<summary>How it works</summary>

Godot reads every controller by button position, not by button name. The bottom face button is A on Xbox, Cross on PlayStation, and B on Nintendo. So one layout works on every controller, and only the names on screen change.

The game reads the name that the controller reports, such as "DualSense Wireless Controller", to choose the button names. A controller of an unknown kind gets Xbox names.

Godot knows most controllers from a shared list of controller mappings. A controller that is not on the list can have its buttons in the wrong places. Steam Input fixes this for games that start from Steam, and it lets each player change any binding.

</details>

<details>
<summary>Why it works this way</summary>

**Six axes** started as the layout that the project owner asked for: each of the six motions has its own input, and the analog triggers give a variable speed forward and back. At first it fired with the bottom face button, so the right thumb left the aim stick to fire. Then the bumpers fired and the D-pad rolled; now the left and right face buttons roll. Weapons on the index fingers, with both thumbs on the sticks, is what players of Overload describe for its gamepad default. Roll moved to the D-pad, not slide, because slide is the main way to dodge: it must be analog and always under the thumb. On the D-pad, the cost was that you could not roll and slide at the same time. On the face buttons, the cost is that you can not roll and turn at the same time.

**Shooter** fixes that weak point. The right trigger fires, so you aim and fire at the same time. To fit six motions on fewer inputs, it uses a "slide modifier", as the Descent games do on the keyboard: hold the left trigger, and the left stick slides up and down instead of forward and back.

Players of Descent and Overload with gamepads use both styles. The search found no published default gamepad layout for Overload or Descent 3, so these layouts do not copy one.

</details>
