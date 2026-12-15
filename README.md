# Engraved Hours

A lone swordsman, an endless dark arena, and a world drawn in letters. Read an attacker's windup, cut across its path, and spend the coins you earn on protection or a pistol.

- **Practice** keeps the original endless arena.
- **Face the Truth** follows a swordsman into the palace to rescue Lini. Defeat the gate guards, survive the courtyard, and face the demon king at the mansion.

Both modes offer **Simple**, which aims at enemies for you, and **Hard**, which follows your cursor and makes shields block attacks from the front. In Face the Truth, the palace journey is marked as **1,000 km**. The fastest direct route takes about ten minutes; fights and detours add travel time.

Hover over the swordsman on the title screen and click **<** or **>** to cycle through four outfits. Your choice carries into both modes and does not change your strength.

![Engraved Hours title screen with the swordsman in a flowing coat](docs/title.jpg)

## Play on Windows

[Download the Windows installer](https://github.com/UjanGuin/Engraved-Hours-ASCII-Event/releases/latest/download/EngravedHours-Setup.exe) or [get the portable ZIP](https://github.com/UjanGuin/Engraved-Hours-ASCII-Event/releases/latest/download/EngravedHours-Windows-x64.zip).

Run the installer, then open **Engraved Hours** from Start and choose **Play**. For the portable edition, extract the entire ZIP and run **EngravedHoursLauncher.exe**.

Setup detects the monitor's current resolution, active refresh rate, and highest supported refresh rate at that resolution. The launcher’s **Display settings** lets you lower the frame-rate limit and render resolution. VSync follows the refresh rate selected in Windows. Actual frame rate depends on the hardware.

The launcher checks GitHub Releases when it opens. When a newer release is available, it shows the notes and asks before downloading. It verifies the installer against the current publisher’s signing key, exits, and then updates. The game can also be launched offline.

The Windows builds use a self-signed publisher certificate. Windows may display an unknown-publisher or SmartScreen prompt. The portable package includes the public certificate. Verify downloaded files against `release/SHA256SUMS.txt`.

## Controls

| Action | Control |
| --- | --- |
| Move forward in the direction you face | W |
| Move left, back, or right relative to the screen | A S D |
| Attack with the equipped weapon | Left mouse button |
| Dash | Space, once every 7 seconds |
| Switch between owned weapons | P |
| Fire the purchased pistol directly | F |
| Throw a knife | Q |
| Activate a stored shield | Right mouse button |
| Camouflage | Stand still and hold G |
| View the map | It opens at the start; press M once more during the run |
| Zoom | Mouse wheel |
| Pause | Esc |

The sword needs time to wind up and travel. A moving opponent can escape its path. A successful cut briefly checks the swing, pushes the opponent back, and leaves a small red drop at the contact point. The coat hem follows changes in speed and direction.

When two blades meet during overlapping swings, they clash and both attacks stop dealing damage.

![A sword cut making contact with an attacker in the ASCII arena](docs/contact.jpg)

## Survive a run

- Defeating stronger attackers earns more score and coins. Power returns after a break from damage.
- Walk over a shield with **6 coins** to collect it. You can store several. An activated shield lasts for **three hits or seven seconds**, whichever comes first.
- The pistol costs **25 coins** and comes with **20 rounds**. It sits a short distance to the right in Practice. In Face the Truth, look ahead and to the right along the route. When empty, find an ammo box to buy **10 rounds for 6 coins**.
- Walk over the knife stand with **30 coins** to buy **three throwing knives**. Find it forward and left of spawn in Practice or near the start of the route in Face the Truth. One knife can defeat a basic enemy.
- Camouflage lasts up to **three seconds** and recharges in **30 seconds**. Moving or attacking reveals you.

## Build from source

Open `Game/project.godot` with **Godot 4.5.1**. Run the built-in game checks with `godot --headless --path Game -- --arena-test`.

For a Windows release, install the Godot Windows export template, Inno Setup 6, Windows SDK SignTool, rcedit and the .NET Framework 4.x C# compiler. Run `Windows/Build.ps1` with the paths to these tools and a code-signing certificate in the current user's Personal store. The script creates the installer, portable ZIP, detached update signature and SHA-256 checksums under `release`. Publish the installer and its matching signature together. Existing launchers verify updates using the same signing key.

Release builds reuse one persistent self-signed publisher certificate. Its public certificate is `Windows/EngravedHours-Publisher.cer`; its thumbprint is `446F9F366BAEDA6BF9A2CAEF99099C7F1D647543`. Keep the matching private key in the Windows `CurrentUser\My` certificate store and back it up securely. The build script is pinned to this certificate and stops if the original private key is missing; it does not create a replacement. Never commit the private key to GitHub. The certificate expires on December 7, 2029.

## License

The source code is available under the [MIT License](LICENSE).
