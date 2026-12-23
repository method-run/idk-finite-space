---
id: controls
title: Controls
summary: How you fly with a controller, or with a keyboard and mouse. Each player picks one of three controller layouts, saved for their kind of controller.
parent: game
kind: reference
code:
  - game/scripts/controls.gd
  - game/scripts/pad_layout.gd
  - game/scripts/pad_diagram.gd
  - game/scripts/pad_editor.gd
  - game/scripts/key_layout.gd
  - game/scripts/key_editor.gd
  - game/scripts/key_diagram.gd
  - game/scripts/controls_page.gd
  - game/scripts/menu_cursor.gd
  - game/scripts/device_presses.gd
  - game/scripts/icon_text.gd
tags: [system/game/controls]
---
# Controls

Each player has their own controller layout. There are three starter layouts. Press View (Xbox), Create (PlayStation), or Minus (Nintendo) to go to the next one, or change it in your menu. On the keyboard, press F1. Customize controller, in your menu, shows your layout, with an icon for each button of your controller.

The game saves each player's layout for their kind of controller. The next time a controller of that kind joins, it starts with that layout.

## Your device

Each player plays on one device: the keyboard and mouse, or one controller. The mouse goes with the keyboard.

- On the start screen, player 1 has no device at first. Their first press decides it: a key, a click, or any button on a controller. On a Steam Deck, that is the Deck's own controls.
- Any button on a controller that no player has joins a new player. So does any key or click while no player has the keyboard, Esc too. A stick counts only when you push it far, and a trigger only when you pull it far. So a stick that drifts, or a trigger that rests half pressed, joins no one. Moving the mouse joins no one either.
- Change device, under the device row on your card, moves you to another device. Press any button on the new device. Any press on your own device cancels.
- When your controller disconnects, your card keeps your place. Connect it again, or press any button on another free device.
- In a game, you keep your device. A keyboard player never takes a controller. A controller that no player has goes to a player who has no device yet, or whose controller disconnected. A key or a click does the same, while no player has the keyboard. Offline, the bottom face button on another controller joins a new player.

See [Game setup](./milestones/11-game-setup.md "game-setup") for how the start screen does this.

## Buttons on the screen

The words on the screen never name a controller's button by its letter, such as A or Cross, since each kind of controller letters its buttons differently. Where the words mean one button, they show its icon from the picture of the controller: for a face button, a triangle in a circle that points to the button's place. Your menu's help says "(icon) chooses", and the keyboard player's corner says "More players: press (icon) on another controller". Where any button works, the words say "any button". Keys keep their names, such as Enter and Esc, since each key has its name on it.

![Player 1 plays on the keyboard, so their corner names Esc, and shows the icon of the button that joins on another controller. Player 2's menu help shows an icon for each button.](media/menu-icons.png)

## See and change your layout

![The picture of the Default layout](media/controller-layout.png)

A picture of a controller shows your layout. It is drawn in outline, in a rainbow shimmer like the grid's. The body has a round top, straight sides that slope out, round snub bottom corners, and a flat bottom. Each bumper is a band along the body's edge near the top, with round outer corners, and each trigger stands up behind its bumper, with a flat top and an upright outer side. The D-pad and face buttons sit high, and the sticks sit below them, nearer the middle. Back and Start are small bullets between them, pointing left and right. The back paddles are not in the picture. The labels are in sections: Movement on the left, Actions and View on the right, and the menu buttons, which are the same for everyone, under the controller. In a game, the menu buttons are Next layout (Select), Confirm (A), Back (B), and Menu (Start). On the start screen, Select is Next and Start is Confirm, since there Select moves down and Start chooses. Each label has its name, and a faint line to its buttons. Under the name, small icons give the buttons, left before right.

The lines run as traces on a circuit board. Each runs level, upright, or at 45 degrees, and turns by 45 degrees at a time. It leaves its button straight for a short way, toward its label's side when it can, and goes round the other buttons. Between its ends it runs at 45 degrees where it can, and level or upright only near its button and its label. Each binding has one line: for a pair, the line goes to the button of the pair nearest the label. When a label has more than one binding, the lines join near the buttons, and one line runs on to the label. Lines that run side by side keep apart. The lines are in front of each other in the order of their labels, top to bottom, then left to right, and the group you are on is in front of all of them. Where a line crosses one in front of it, it stops a few pixels short on each side, with a short cap along the line in front, so crossing lines never touch.

The D-pad, the face buttons, and the sticks are the same size, with about the same gap between each two, so lines run between them cleanly. The triangles on the buttons and in the icons are filled.

The columns of labels and the controller stay in the same place when you change a button: each column is as wide as its widest name, or the widest row of icons any layout can have. Each column of labels is in the middle of the room between the controller and its edge of the screen. Then both columns move out from the controller by the same amount, to leave room for the lines, but never nearer the edge than a small margin. Each button has a few ways out of the controller to each side, worked out once, in about a second, the first time the page opens. After that, a layout takes a tenth of a second or less: each line takes the way out that ends nearest its label's height and keeps clear of the lines in front, and a short join runs from there to the label. Only a line with no way out that fits is laid out again. A second button of the same label joins the first line near the buttons. Each layout is kept once it is laid out.

The icons have no letters for the face buttons, since each kind of controller letters them differently. A triangle points the button's way. A face button is a triangle in a circle, and a D-pad direction a triangle in a rounded square. A trigger and a bumper have their shapes in the picture of the controller, so the left and right ones mirror each other. A stick direction is a circle with L or R and a triangle at its edge, and a stick click a circle with L or R in two rings. Back and Start are bullets that point left and right.

- On the start screen, A on Customize, under Layout on your card, opens it in your card. Back and Confirm are a bar along the bottom of your card, where the Ready bar is. Back puts your controls back as they were when you opened it, and Confirm keeps them. B goes to Back first. Start does what A does, so Start on Confirm confirms.
- In a game, A on Customize controller, in your menu, opens it in a card of its own. B, or Back at the top right of the card, goes back to the menu.

On the page:

- Up and down, or Select (the Back button), go through the labels: the left column top to bottom, then the right column, then Restore defaults at the bottom of the page. The label you are on is gold, and a group's lines are gold and its buttons are filled.
- Each look label has a small Invert switch under it, set in a little. Its box is ticked when it is on. A turns it on or off.
- Left and right change the starter layout.
- A on a group starts a change. Press the new button. For a pair, press one button of the new pair. When only one button finishes the pair the way the group needs, the pair is done at once. Otherwise the picture rings the buttons that would finish it: press one of them. Back cancels.
- Across, the left button does the first action, such as roll left. Up and down, the upper button does the first action. For forward / back and colour, the button you press first does the first action.
- A new binding replaces all of the group's buttons. Fire on RB, LB, and the paddles becomes fire on the one new button.
- A button that another group had goes to that group in a swap: it takes your group's old button, if that fits. The picture flashes the groups that changed. A group that nothing fits is left with no button, and its label says "Not set".
- The title says "(changed)" once you change a button. Restore defaults goes back to the starter layout, and keeps inverted look.
- Every change is saved at once. Changing buttons needs a controller: the keyboard has its own controls.

![Changing forward / back: RT is pressed, and LT and RB are ringed](media/controller-layout-change.png)

## The starter layouts

| Action | Default | Stick moves | No bumpers |
|---|---|---|---|
| Forward / back | RT / LT | Left stick up / down | A / B |
| Strafe left / right | Left stick | Left stick | Left stick |
| Strafe up / down | Left stick | Y / A | Left stick |
| Look | Right stick | Right stick | Right stick |
| Roll left / right | X / B | X / B | X / Y |
| Fire | RB, LB | RB, LB | RT, LT |
| Afterburner | Click the left stick | Click the left stick | Click the left stick |
| Lock on | Click the right stick | Click the right stick | Click the right stick |
| Colour of your energy | D-pad left / right | D-pad left / right | D-pad left / right |
| Change the view | D-pad up | D-pad up | D-pad up |

The table uses Xbox names. The buttons are the same by position on every controller: on PlayStation, A is Cross, B is Circle, X is Square, and Y is Triangle.

- **Default** gives each of the six motions its own input, and the analog triggers give a variable speed forward and back.
- **Stick moves** is like a first-person shooter: the left stick moves forward, back, left, and right, and the top and bottom face buttons strafe up and down.
- **No bumpers** fires with the triggers, for controllers whose bumpers are hard to reach. Forward and back are face buttons, so they go at full speed or not at all.

## Lock on

Lock on turns your nose to a target and keeps it there.

- Press lock to lock on the ship or drone nearest the line that your shots fly. It must be in your shots' range, within 30 degrees of your nose, and not behind rock.
- While the lock holds, your nose follows the target, as fast as your ship can turn and no faster. The lock takes your look. You still roll, move, fire, and change colour.
- A small broken triangle, in your colour, marks the target.
- Press lock again to end the lock. When another target is now nearer the line of your shots, the lock moves to it instead.
- The lock also ends when the target burns its afterburner, leaves your screen, or is destroyed.

In the curved view, your shots' line and every target bend the same way, so the target nearest the line on screen is the one that the lock picks.

## In every layout

- Menu (Xbox), Options (PlayStation), or Plus (Nintendo) opens your menu. In the menu, the D-pad moves, A chooses, and B closes. The left stick moves your cursor: see [The menu cursor](#the-menu-cursor). These buttons do not change with the layout, so that no player can lose the menu.
- On the start screen, the D-pad moves, and A or Start chooses. Select moves down, as D-pad down does: it is View on Xbox, Create on PlayStation, and Minus on Nintendo. The left stick moves your cursor. B does nothing there, except in Customize and in the credits, where it goes back. On the keyboard, Enter or Space chooses, and Tab moves down.
- D-pad up changes the view. It goes through four views in turn: curved from the cockpit, curved from behind the ship, flat from behind the ship, and flat from the cockpit. In the black hole level, it changes between the cockpit and behind the ship.
- The colour of your energy sweeps around the colour wheel: once around in 2 seconds.
- The sticks ignore small movements, up to 22% of their travel, so that a stick that does not quite centre does not turn the ship.
- The back paddles on an Xbox Elite or DualSense Edge controller fire.
- Push the right stick up, and the nose goes up. Your menu can invert look up and down, and look left and right. Inverted look turns the mouse too.

### Pairs

Actions come in groups. Some groups are pairs, such as forward and back, and take two inputs that sit next to each other: two directions of a stick or of the D-pad, two face buttons, the two triggers, the two bumpers, or the bumper and trigger on one side.

- Strafe left / right, look left / right, and roll take a pair across.
- Strafe up / down and look up / down take a pair up and down.
- Forward / back and colour take a pair either way.
- A diagonal pair, such as the bottom and right face buttons, fits any group.

Changing single buttons on the picture of the controller comes next. These rules decide which pairs it offers.

## The menu cursor

![Four players on the start screen. Player 1's cursor is on the right arrow of their ship. Player 2's cursor is on +. Player 3's cursor is dim over player 1's card, and player 3's mote circles +. Player 4's cursor is on Start.](media/menu-cursor-start-screen.png)

On the start screen, in Customize, on the credits page, and in your menu during a game, your left stick moves a cursor. It is a small ring in your colour. Each player has their own cursor.

There are two ways to move in a menu, and you can change between them at any time:

- **Cycling:** the D-pad and Select go from place to place, as they always did. Your cursor hides.
- **Pointing:** push the left stick, and your cursor shows over the place that you are on. Then it goes where you push. The place under it becomes your place: it goes gold, with a click, as when you move there with the D-pad.

How the cursor works:

- The stick ignores small movements, up to 22% of its travel, as it does in flight. A small push moves the cursor slowly, so you can aim. A full push builds up speed, and crosses the screen in about a second.
- A or Start chooses the place under your cursor. In your menu during a game, A chooses, and Start still closes the menu.
- The arrows of a value, such as the ◂ and ▸ of "◂ Easiest ▸", are places of their own. Over an arrow, the dot in your ring turns into an arrow. A on the left arrow steps back, and A on the right arrow steps on. A on the rest of the value does what A does there with the D-pad: on most values, it steps on. + and − are two places.
- Over a place that you cannot choose, such as another player's card or empty space, your ring is dim, and A does nothing. Your place stays where it was.
- On a place for everyone, such as + or Start, your cursor shows where you are, so you have no mote there. The players who cycle still have their motes.
- The D-pad or Select hides your cursor. The press then does what it always does, from the place where your cursor was. So you can point at a place, and go on from there with the D-pad. Your cursor shows again when the stick comes back to the middle and you push it again.
- In Customize, B or Esc hides your cursor too, since it goes to Back.
- When every player is ready, every cursor hides, and every player is on Start. One more A starts the match.
- Your cursor stays on the screen. In Customize, it stays in your card. In a game, it stays in your own view.
- Near the top or the bottom of a list that scrolls, such as the credits, the cursor scrolls it.
- In your menu during a game, each setting has a ◂ and a ▸, as on the start screen. Point at one and press A to change the setting.
- While you choose a new button, the cursor waits, so the left stick is free to choose. A stick that you hold when the change starts counts only after it comes back to the middle. So the push that brought you there is not the new button.

On the keyboard, the mouse moves the cursor of the player who has the keyboard. A left click chooses the place under it. The arrow keys, W A S D, and Tab hide the cursor, as the D-pad does. Enter and Space still choose the place that you are on. While you choose a new key, the mouse does not move the cursor.

![Player 2 customizes. Their cursor is on Fire, and Fire is gold.](media/menu-cursor-customize.png)

![Two players have their menus open in a game. Player 1's cursor is on the < of Bots. Player 2's cursor is on Resume. Each cursor stays in its own view.](media/menu-cursor-in-game.png)

## Keyboard and mouse

One player at a time plays on the keyboard and mouse. It can be any player, not only player 1. That player has no controller. On the start screen, when no player has the keyboard, any key or click joins a new player on it. See [Your device](#your-device).

The default keys:

| Action | Keys |
|---|---|
| Move forward, back, left, right | W, S, A, D |
| Slide up, down | Space, Shift |
| Turn and pitch | Mouse, or the arrow keys |
| Roll left, right | Q, E |
| Fire | Left click, or F |
| Afterburner | Right click, or Ctrl |
| Lock on | Middle click, or T |
| Change the view, as D-pad up | C |
| Colour of your energy | Z, X |
| Next level | F2 |
| Next controller layout | F1 |

Click in the window to turn with the mouse. Press Esc to free the mouse.

### Change your keys

![The Keyboard and mouse tab on the start screen, choosing a new key for fire](media/keyboard-tab.png)

A picture of your keys shows each action with its keys and mouse buttons. It is drawn as the picture of the controller is, but with no keyboard.

- On the start screen, Customize has a Keyboard and mouse tab for the player who plays on the keyboard. Tab switches between it and the Controller tab. The keyboard player has no controller, so they start on the Keyboard tab.
- In a game, Customize keyboard, in the keyboard player's menu, opens the picture in a card of its own. Backspace, or Back at the top right of the card, goes back to the menu.

On the picture:

- The labels are in sections: Movement, Look, Actions, View, Mouse and wheel, and Fixed keys. Each section has its name in a box. Each label has its name, and under it, each key in a small key cap. "/" stands between the two actions of a pair, and "," between two keys of one action. A mouse button is a small mouse with that button filled, and an arrow key shows its arrow.
- Up and down go through the actions, section by section. The action that you are on is gold.
- Enter on an action starts a change: press the new key or mouse button. The action's key caps pulse. Esc cancels. Esc, F1, and F2 are fixed, so you cannot choose them.
- A new key replaces all of the action's keys. A key that another action had goes to that action, in place of your action's old key. The picture flashes the actions that changed.
- Mouse left / right, mouse up / down, wheel up / down, and wheel left / right each drive an action pair, or nothing. Left and right change the pair. By default the mouse looks, and the wheel does nothing. Moving the mouse right or down, or the wheel down or right, does the second action of the pair: look right, look down, or back. One notch of the wheel does it for a tenth of a second.
- Restore defaults, under the sections, goes back to the default keys.
- The game saves your keys for your player number. Every change is saved at once.

## Top-down levels

In a top-down level, such as the Arena, every player flies with two sticks. The layouts above do not change, and they come back in the 3D levels.

| Action | Controller | Keyboard and mouse |
|---|---|---|
| Move | Left stick | W, A, S, D |
| Aim | Right stick | Mouse |
| Fire | Right stick, pushed far; RT; and your fire buttons | Left click, and your fire keys |
| Afterburner | LT, and your afterburner buttons | Shift, Space, and your afterburner keys |
| Colour of your energy | Your colour buttons | Your colour keys |

RT and LT fire and burn only when your layout does not use them for fire, the afterburner, or colour. When you let go of the left stick, the ship brakes. See [Top-down arena](./milestones/12-top-down.md "top-down").

<details>
<summary>How it works</summary>

Godot reads every controller by button position, not by button name. The bottom face button is A on Xbox, Cross on PlayStation, and B on Nintendo. So one layout works on every controller, and only the names on screen change.

The game reads the name that the controller reports, such as "DualSense Wireless Controller", to choose the button names. A controller of an unknown kind gets Xbox names.

Godot knows most controllers from a shared list of controller mappings. A controller that is not on the list can have its buttons in the wrong places. Steam Input fixes this for games that start from Steam, and it lets each player change any binding.

</details>

<details>
<summary>Why it works this way</summary>

**Default** started as the layout that the project owner asked for: each of the six motions has its own input, and the analog triggers give a variable speed forward and back. At first it fired with the bottom face button, so the right thumb left the aim stick to fire. Then the bumpers fired and the D-pad rolled; now the left and right face buttons roll. Weapons on the index fingers, with both thumbs on the sticks, is what players of Overload describe for its gamepad default. Roll moved off the D-pad, not slide, because slide is the main way to dodge: it must be analog and always under the thumb. On the face buttons, the cost is that you can not roll and turn at the same time.

**Stick moves** replaced an older "Shooter" layout. Shooter held the left trigger to make the left stick slide up and down, as the Descent games do on the keyboard. Stick moves puts strafe up and down on the face buttons instead, so it needs no held button.

Players of Descent and Overload with gamepads use both styles. The search found no published default gamepad layout for Overload or Descent 3, so these layouts do not copy one.

</details>
