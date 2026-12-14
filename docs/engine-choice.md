---
id: engine-choice
title: Why Godot
summary: The game uses Godot 4 with GDScript. Godot is open source, it exports to every target platform, and custom shaders are easy to write.
parent: finite-space
kind: reference
status: done
order: 3
aliases: [Why Godot]
tags: [system/engine-choice]
---
# Why Godot

<!-- idk-plans:progress:start (generated) -->
● 100% (1/1)
<!-- idk-plans:progress:end -->

The game uses Godot 4, and the game logic is in GDScript.

- **Licence.** Godot has the MIT licence, so anyone can build the game and the engine without a fee or an account.
- **Platforms.** Godot exports to Mac, Windows, Linux, Steam Deck, and the web.
- **Shaders.** The colour math for weapons and shields needs custom shaders, and Godot has a simple shader language.
- **Split screen.** Couch play needs one view for each player, and Godot has a ready-made tool for that.

<details>
<summary>Rules that follow from this choice</summary>

- Use GDScript, not C#. The web export does not support C#.
- Write the movement of ships and shots as our own code, not with Godot physics. Godot physics does not understand looping space, and no other engine does.
- Online play in a browser allows only WebRTC and WebSocket connections. Choose a network design that works with those.

</details>

<details>
<summary>What we did not choose</summary>

- **Unity.** Its licence is closed, and every contributor needs a Unity account.
- **Unreal.** It has no web export, and it is heavy for a simple game. Its best tools depend on its own physics, which we replace.
- **Bevy.** It fits a custom simulation well, but it has no mature editor, and the code is Rust.
- **Babylon.js.** It is the best choice if web play and a shared Node server matter most. Steam and couch play need more work there.

</details>
