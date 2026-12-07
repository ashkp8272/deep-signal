# Deep Signal

Pilot a research submarine through a dark cave, collect three samples and reach the exit beacon before your oxygen runs out. Each sonar ping reveals nearby objects for two seconds. The next ping becomes available five seconds after the first.

![A sonar pulse reveals a research sample, a wreck recorder, an oxygen tank and a sharp rock in the cave.](docs/sonar.png)

## Play on Windows

Open the project in Godot and press **F5**, then choose **Start dive**. If you have the standalone Windows build, extract **Deep Signal Windows.zip** and double-click **Deep Signal.exe** on 64-bit Windows.

| Control | Action |
| --- | --- |
| W, A, S, D | Steer up, left, down and right |
| Space | Send a sonar pulse |
| Esc | Pause or resume |
| R | Restart the dive |
| Tab, then Enter | Select and activate a menu button |

Swim close to a sample to collect it. A green tank can refill your oxygen once. Three hits against sharp rock end the dive. An optional shipwreck recorder holds a clue about the missing crew.

## Open the source

Use **Godot 4.4.1 Standard**. In the Project Manager, choose **Import**, select this folder’s `project.godot`, then open the project. Press **F6** with `Main.tscn` open or **F5** to run the game.

| File | Role |
| --- | --- |
| `Main.tscn` and `main.gd` | Scene setup, movement, sonar, oxygen, pickups and game states |
| `cavern.gd` | Draws the cave, submarine, sonar and collectibles |
| `hud.gd` and `menus.gd` | Dive instruments, feedback, buttons and debriefs |
| `audio.gd` | Generates and plays seven sound effects |
| `art/` and `docs/` | Game icon and gameplay screenshot |
| `tests/test_dive.gd` | Automated gameplay and menu checks |

## Run the tests

With the Godot executable available as `godot`, run this from the repository root.

```sh
godot --headless --path . --script res://tests/test_dive.gd
```

The suite runs 29 checks, including a full dive driven by WASD, then clicks **Quit game** and verifies that the process exits.

## Export for Windows

Install the matching **4.4.1** export templates in Godot’s **Editor → Manage Export Templates**. Create a `build` folder at the repository root, then run the bundled Windows Desktop preset.

```sh
godot --headless --path . --export-release "Windows Desktop" "build/Deep Signal.exe"
```

The preset embeds the game data in the executable. To customize Windows executable metadata or its icon, configure the resource editor in Godot’s editor settings.
