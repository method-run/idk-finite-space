---
id: shared-keyboard
title: Sharing one keyboard
summary: A plan, for review, for two players on one keyboard. Each player has one half of the keys, and one of them also has the mouse.
parent: game-setup
kind: plan
tags: [system/milestones/game-setup/shared-keyboard]
aliases: [Sharing one keyboard]
---
# Sharing one keyboard

This is a plan for review. Nothing in it is built yet. It says how two players share one keyboard, or one keyboard and one mouse: how they join, which keys each player has, who has the mouse, and how the menus work. The tasks are in [Game setup](../milestones/11-game-setup.md "game-setup"), under the task for the keyboard: see [What to build first](#what-to-build-first).

## The plan in short

- The keyboard has two halves, left and right, by the place of each key. Each half is a device of its own, as a controller is.
- A first key press still gives a player the whole keyboard and the mouse. To share the keyboard, that player picks a half on their card. Then a key on the other half joins a new player.
- The mouse goes with the right half. Each half also works with keys alone.
- Each half has its own keys to fly, its own keys for the menus, and its own saved keys. Esc opens the menu of the player on the left half, and Backspace opens the menu of the player on the right half.
- When one of the two players leaves, the other player gets the whole keyboard and the mouse back.

## The two halves

The line between the halves runs between 5 and 6, T and Y, G and H, and B and N. Touch typists split the keyboard between their hands there.

| Row | Left half | Right half |
|---|---|---|
| Numbers | The key left of 1, then 1 to 5 | 6 to 0, - and =, and Backspace |
| Top letters | Tab, and Q W E R T | Y U I O P, [ and ], and the backslash key |
| Middle letters | Caps Lock, and A S D F G | H J K L, ; and ', and Enter |
| Bottom letters | Left Shift, and Z X C V B | N M , . /, and Right Shift |
| Bottom row | Left Ctrl, Left Alt, the left Cmd or Windows key, and Space | The right Cmd or Windows key, Right Alt, and Right Ctrl |
| The rest | Esc | The arrows, Insert, Delete, Home, End, Page Up, Page Down, and the number pad |

- The halves go by the place of each key, not by the letter on it. Godot gives each key a code for its place, so the halves are the same on a French, a German, or a Dvorak keyboard. This page names each key as a US keyboard does. On the screen, each key has the name that the player's own keyboard gives it.
- Space is long, and it is under both players' thumbs. It is the left half's key. The right half's keys stay away from it.
- The left Shift, Ctrl, and Alt keys are the left half's. The right ones are the right half's.
- The function keys, F1 to F12, are in no half. See [Fixed keys](#fixed-keys).
- No default key of a half is Ctrl, Alt, Cmd, or the Windows key. With the other player's keys, these keys make shortcuts of the computer. On a Mac, Control with an arrow key goes to another desktop, and Cmd with Q quits the game. On Windows, Alt with Tab goes to another program, and Ctrl with Esc opens the Start menu.
- The game sees two keyboards as one keyboard. So each player can use their own half on a keyboard of their own.

## Joining and leaving

### Split the keyboard

- A first press works as it does today. While no player has the keyboard, any key or click gives the whole keyboard and the mouse to a player. Their card's device row says "Keyboard and mouse".
- On the card of the player who has the keyboard, the device row has ◂ and ▸. Left and right step through "Keyboard and mouse", "Keyboard, left half", and "Keyboard, right half, and mouse". A controller player's device row does not change: only Change device changes it.
- No step leaves the player without a device: they always keep a half. So the rule that no player can strand themselves still holds.
- When the player picks a half, the other half is free. The Join locally card says so: "Press any button on a controller, or any key on the right half of the keyboard, to join."
- A key on the free half goes where a press on any free device goes: to a player with no device, to a player who waits in Change device, to a player whose controller disconnected, or else to a new player. The press does nothing else.
- A click alone does not join, even when the free half has the mouse. So a click by the left player does not join a new player by mistake.
- The new player's card says "Keyboard, left half" or "Keyboard, right half, and mouse". When both halves have a player, neither device row can step, so they have no ◂ and ▸.
- Change device works for a half as for a controller. The card says "Press any button on the new device", and "To cancel, press any key on your half." A key on a free half moves the player to that half.
- A change of half, as any change of device, makes a ready player not ready.
- While one player has the whole keyboard, the Join locally card also says how to share it: "To share the keyboard, the keyboard player picks a half on their card."

Ways to split, with the one that this plan recommends first:

1. **Left and right on the device row.** It adds no place to the card. The player sees the names of both halves, and picks the half on their side of the desk. No key pressed by mistake can split the keyboard.
2. **Change device.** The card waits, and a key on one half keeps that half for the player. But in Change device, a press on the player's own device cancels, and both halves are their own device. So the rule would change for the keyboard only.
3. **A join key on each half.** For example, Enter on the right half splits the keyboard at once. No step on the card is needed. But the keyboard player presses Enter too, so one press by mistake takes half of their keys.

### Merge it again

- When one of the two players drops out, or moves to a controller in Change device, the other player gets the whole keyboard and the mouse back. Their device row says "Keyboard and mouse" again, and their keys for the whole keyboard come back as they were.
- On the start screen, this happens at once. In a match, the other player keeps their half until the match ends, so their keys do not change while they fly.
- A player who picks a half while the other half is free keeps it. The keyboard merges only when the other half's player leaves.

The other way is to keep the half, and let the free half wait for a press, as a free controller does. Then the next player joins with one key. But a player alone on the left half has fewer keys than the whole keyboard gives, and nothing tells them so.

## Who gets the mouse

**Recommended: the mouse goes with the right half.**

- Each half works with keys alone. So two players can share a keyboard with no mouse. The mouse only adds to the right half.
- The right half has room for two hands: the left hand on I J K L, and the right hand on the arrows. So its player flies as on the whole keyboard today, six keys to the right. With the mouse, the right hand moves from the arrows to the mouse.
- A desk mouse is usually right of the keyboard, next to the right half. So nobody moves it, and the two players' arms stay apart.
- Each half has one set of default keys, and one set of saved keys.

The cost: the left half has room for one hand only. In 3D, its player looks with W A S D, and moves with the keys around them. This is the weakest seat, and the handicap and Lock on help it. On a laptop, the trackpad is under the left player's right hand, but the trackpad is the right half's. So on a laptop, the right player uses the arrows.

Other ways:

- **The mouse goes with the left half.** Then both players have two hands: W A S D and the mouse, and I J K L and the arrows. The left half's keys are today's keys without the arrows, and a laptop's trackpad is under the left player's right hand. But the left half cannot look without the mouse. So two players on a keyboard alone need a second layout for the left half. And a desk mouse has to move to the middle, in front of the keyboard.
- **The mouse as a device of its own.** One player plays on the mouse alone, and the other player keeps the whole keyboard, with both hands. The mouse looks, the left button fires, and the right button flies forward. In a top-down level, the ship faces the pointer, so the mouse alone plays well there. But in 3D, a player on the mouse alone cannot strafe or roll. And they need a way to open their menu without a key.
- **A choice.** The player who splits the keyboard picks the half that has the mouse, to suit their desk. Then the left half needs its second layout, and the device row has five values. It can come later, after play tests.

## Default keys

These are first keys, to tune in play tests. Each key is named as on a US keyboard.

### 3D flight

| Action | Left half: keys only, one hand | Right half: two hands, or one hand and the mouse | Whole keyboard, today |
|---|---|---|---|
| Look: turn and pitch | W A S D | The arrows, or the mouse | The mouse, or the arrows |
| Forward / back | Left Shift / Tab | I / K | W / S |
| Strafe left / right | Z / C | J / L | A / D |
| Strafe up / down | R / F | H / N | Space / Shift |
| Roll left / right | Q / E | U / O | Q / E |
| Fire | Space | ;, or left click | F, or left click |
| Afterburner | V | P, or right click | Ctrl, or right click |
| Lock on | X | Right Shift, or middle click | T, or middle click |
| Change view | 3 | . | C |
| Colour left / right | 1 / 2 | M / , | Z / X |
| Menu | Esc | Backspace | Esc |

Where the keys are, with the middle of the keyboard between the two tables:

| Left half | Edge | | | | | Middle |
|---|---|---|---|---|---|---|
| Numbers | | 1: colour left | 2: colour right | 3: view | 4 | 5 |
| Top | Tab: back | Q: roll left | W: look up | E: roll right | R: strafe up | T |
| Middle | Caps Lock | A: look left | S: look down | D: look right | F: strafe down | G |
| Bottom | Left Shift: forward | Z: strafe left | X: lock on | C: strafe right | V: afterburner | B |
| Thumb | Space: fire | | | | | |

| Right half | Middle | | | | | Edge |
|---|---|---|---|---|---|---|
| Top | Y | U: roll left | I: forward | O: roll right | P: afterburner | [ |
| Middle | H: strafe up | J: strafe left | K: back | L: strafe right | ;: fire | ' |
| Bottom | N: strafe down | M: colour left | ,: colour right | .: view | / | Right Shift: lock on |
| Arrows | | ←: look left | ↑: look up | ↓: look down | →: look right | |

- **The right half** has most of today's keys, six keys to the right: I J K L for W A S D, U and O for Q and E, ; for F, and M and , for Z and X. Its arrows look, as they do today. With the mouse, the mouse looks too, and its buttons fire, burn, and lock on, as on the whole keyboard.
- **The left half** has one hand, so its ring, middle, and index fingers aim: W A S D look, as the arrows do on the whole keyboard. The little finger holds Left Shift to fly forward, and the thumb fires with Space. The keys around W A S D strafe, roll, and burn.
- The left half keeps off T, G, and B, at the middle of the keyboard. So the two players' fingers do not meet there.
- No action is dropped. But one hand holds about three keys at once, so the left player cannot aim, strafe, and roll at the same time. Lock on turns their nose for them, so X is close to the hand.
- To combine more, a held key could make W A S D strafe, as the Descent games did. That frees Z, C, R, and F, but it adds a rule to learn. Play tests can say if it is needed.

### Top-down levels

| Action | Left half | Right half | Whole keyboard, today |
|---|---|---|---|
| Move | W A S D | I J K L | W A S D |
| Aim | The way that the ship moves | The arrows, which fire too, or the mouse | The mouse, or the arrows, which fire too |
| Fire | Space | ;, the arrows, or left click | F, the arrows, or left click |
| Afterburner | Left Shift, or V | H, P, or right click | Shift, Space, Ctrl, or right click |
| Colour left / right | 1 / 2 | M / , | Z / X |

- The right half has today's top-down keys, moved over: I J K L move, and the arrows aim and fire.
- The left half has no keys to aim with, so aim goes with movement. The ship turns to face the way that it moves, as it does on the afterburner today, and Space fires ahead. When the ship stops, it keeps its aim.

### Keyboard limits

- Many cheap keyboards are wired as a grid. When three pressed keys share wires, a fourth key can look pressed. So the keyboard blocks one of them, and some sets of three keys fail. The grid is different on each keyboard, so no layout avoids every bad set.
- Many keyboards also send at most six keys at once, and Shift, Ctrl, Alt, and Cmd do not count toward the six. Two players who each hold three keys reach that limit.
- So the layout keeps the number of held keys low:
  - The left player flies forward on Left Shift, which does not count toward the six.
  - With the mouse, the right player looks and fires on the mouse, not on keys.
  - Lock on holds the aim, so a player can let go of their look keys.
  - The look keys of the two players, W A S D and the arrows, are at the two ends of the keyboard.
- A key test on the Keyboard page lights each key while it is held. Two players press their keys together, and see which key drops out. Then they move that action to another key.
- On Windows, Right Shift held for 8 seconds asks to turn on Filter Keys, and five presses of Shift in a row ask to turn on Sticky Keys. So Right Shift only locks on, with one press. Play tests on Windows check Left Shift for the left player's forward.

## Menus

| | Left half | Right half | Whole keyboard, today |
|---|---|---|---|
| Move | W A S D | The arrows, or I J K L | The arrows, or W A S D |
| Choose | Space | Enter | Enter, or Space |
| Open the menu, go back, close it | Esc | Backspace | Esc opens and closes, and Backspace goes back |
| Move down, and switch tabs in Customize | Tab | Right Shift | Tab |
| Cursor | None | The mouse: a left click chooses | The mouse |

- Each half moves only its own player's place and cursor. A key on the other half is the other player's.
- The right half's player points with the mouse, as the keyboard player does today. The left half's player has no cursor. Their keys go from place to place, as the D-pad does.
- Each half's menu key opens only its own player's menu. The pause counts it as that player's menu.
- The words on the screen name each half's own keys. The corner of the left half's player says "Esc: menu and controls", and the corner of the right half's player says "Backspace: menu and controls". The menu's help, the Ready bar, and the hints on the start screen name Space or Enter, the key that chooses.
- On a page of the menu, such as Customize keyboard, the menu key goes back to the menu. In the menu, it closes the menu. So each half needs one key for both, and a page takes two presses to close.
- In 3D, the right half's Backspace frees the mouse, as Esc does today. The left half's Esc does not free it, since the right player can still fly with the mouse.
- On the start screen, Esc and Backspace go back only in Customize and in the credits, as today.
- The right half's menu key is Backspace, because every keyboard has it at the top right, and players know it as a key that goes back. On a Mac, it is the key named delete. Enter chooses, and most laptops have no Home, End, or Delete keys above the arrows.

### Customize a half

- Customize keyboard, in the menu, and the Keyboard tab, on the start screen, show only the player's half: its actions, its keys, and its fixed keys. The title says "Keyboard, left half" or "Keyboard, right half". Only the right half has the section for the mouse and the wheel.
- A small picture of the keyboard, with the player's half in their colour, shows on the page and on their card's device row. So each player sees where their keys are.
- When the player picks a new key, only a key on their half counts. A key on the other half is the other player's, so it does what it does for them, and the page waits.
- While a player picks a new key, a key on a free half does not join a new player. The page says "J is on the right half. Choose a key on your half."
- The half's menu key and the function keys are fixed, as Esc, F1, and F2 are today. The page says "Backspace is fixed. Choose another key."
- A swap stays in the half: a key that another action of the half had goes to that action.
- Restore defaults puts back the half's default keys.

## Fixed keys

- **Esc** opens the menu of the player on the left half. Neither half can choose it.
- **Backspace** opens the menu of the player on the right half, while the keyboard is split. The right half cannot choose it. On the whole keyboard, it goes back, as today.
- **F2** goes to the next level, offline, as today. It is a key for everyone, so a player on either half can press it.
- **F1** goes to the next controller layout of the keyboard player, as today. A player on a half has no controller, so F1 does nothing while the keyboard is split.
- The whole keyboard keeps Esc, F1, and F2 as they are today.
- On a Mac, the function keys need the fn key, unless the Mac uses them as standard function keys.

## What is saved

- Each half has its own keys in the controls file, for every player who plays on it: one set for the left half, and one set for the right half, with the mouse and the wheel. The game saves a controller layout for its kind of controller in the same way.
- The whole keyboard keeps its keys by player number, as today. When the keyboard merges, those keys come back.
- Every change is saved at once, as today.
- The game does not save who has each half. As with controllers, the first presses decide again each time.

The other way is to save each half by player number, as the whole keyboard is. But player numbers change when players join, drop out, and change devices. The half stays at the same place on the desk, and its keys fit the hand at that place.

## Edge cases

- **One player on the whole keyboard.** Nothing changes for them: the same keys, the same menu keys, and the mouse. Their device row has ◂ and ▸, and the Join locally card says how to share the keyboard.
- **Two halves and controllers.** Up to four players: two on the keyboard, and two on controllers. Each half is one device in the order of free devices. In a match, a player on a half never takes a controller, as the keyboard player does not today.
- **Online.** Only the players on one machine share its keyboard, so each machine splits its own keyboard. A card from another machine names the half, as it says "Keyboard and mouse" today. The lobby takes a half as a device, with one player on each half of each machine.
- **A customized key.** A player's keys for the whole keyboard do not move to a half. A half starts with its own default keys, and the whole keyboard's keys wait until the keyboard merges. A saved key that is not on its half, from an old or an edited file, is dropped, and its action says "Not set". A player can never choose a key on the other half.
- **The mouse in 3D.** A click in the window lets the right half's player turn with the mouse. Only their Backspace frees the mouse.
- **A half alone.** A player who picks a half while the other half is free plays on their half. In a match, a key on the free half goes to a player who waits for a device. Else, it does nothing.
- **A Steam Deck.** It has no keyboard. A keyboard connected to it works as on a computer.

## Open questions

1. Which half gets the mouse: the right half, as this plan recommends, the left half, or a choice when the keyboard splits?
2. Is the left half's layout for one hand good enough in 3D? Or should a held key make W A S D strafe, as in the Descent games?
3. In a top-down level, should the left half's ship only face the way that it moves? Or should Q and E turn its aim, so that it can fire to the side?
4. Should the keyboard merge when one of the two players leaves, as this plan recommends? Or should the free half wait for the next player?
5. Should a key on a free half join a new player during a match, offline, as the bottom face button on a free controller does?
6. Is Backspace a good menu key for the right half?
7. Today the whole keyboard has Ctrl for the afterburner, and the arrows to look. On a Mac, Control with an arrow key goes to another desktop, unless the player turns that shortcut off. Does this happen in play now? If it does, should the afterburner move off Ctrl on the whole keyboard too?

## What to build first

The tasks go smallest useful first. The first task puts two players on the halves from the command line, so that play tests try the keys and the keyboard limits before any work on the start screen. Splitting on the start screen, Customize, and the names of the keys come after it.

## Notes for the build

- A key's half comes from its physical key code, which is the code for its place. The keyboard layout already saves keys by these codes.
- Godot gives the left and the right Shift keys one code, and the same for Ctrl and Alt. The key event's location tells them apart. So each half follows its own Shift key from its key events. `Input.is_physical_key_pressed()` cannot tell the two Shift keys apart.
- `DisplayServer.keyboard_get_label_from_physical()` gives a key's name on the player's own keyboard, such as Z for the place of W on a French keyboard. Today the Keyboard page shows the US names.
- The lobby needs a device value for each half, next to `LobbyPlayer.KEYBOARD`. The host's check of devices must accept these values.
- The menu input actions, such as `menu_up`, have the keys of the whole keyboard. Each half needs its own menu keys, so that the start screen and the world know which player pressed.
- The top-down keys, which are fixed in `TwinStickPilot` today, come from the half.
