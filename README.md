# Cashier Chaos

![Cashier Chaos Cover](docs/cover.png)

**Scan fast. Stay accurate. Survive the rush.**

[Play Cashier Chaos on itch.io](https://ayuxh.itch.io/cashier-chaos)

Cashier Chaos is a cross-platform 2D pixel-art supermarket cashier simulation game developed using Godot Engine and GDScript.

Manage a busy supermarket checkout, scan groceries, bag products, process payments and serve customers before your shift ends.

## Game Information

| Property | Details |
|---|---|
| Developer | Ayush Shaharkar |
| Engine | Godot 4.7.2 |
| Language | GDScript |
| Genre | Simulation / Time Management |
| Platforms | Windows, Web, Android |
| Version | 1.0.0 |
| Status | Completed |

## Features

### Supermarket Simulation

- Autonomous customer spawning and movement
- AStar-based pathfinding and obstacle avoidance
- Customer shopping behaviour
- Dynamic checkout queue management
- Animated pixel-art characters

### Checkout Mechanics

- Drag-and-drop grocery scanning
- Interactive product bagging
- Randomized customer shopping orders
- Product catalogue and pricing system
- Cash payments and manual change calculation
- Simulated card payments and PIN verification
- Declined card transaction handling

### Gameplay Systems

- Three-minute supermarket shifts
- Increasing difficulty and customer rush
- Customer patience management
- Revenue and transaction tracking
- End-of-shift performance reports
- Persistent local high scores

### User Experience

- Animated main menu
- Procedural sound effects
- Background music and ambient audio
- Pause menu and persistent volume settings
- Smooth scene transitions
- Desktop mouse and mobile touch controls

## Technical Stack

- Godot Engine 4
- GDScript
- AStar Pathfinding
- TileMapLayer
- Sprite Animation
- Signal-Based Communication
- Modular Scene Architecture
- Procedural Audio Generation
- Local Data Persistence

## Technical Architecture

| Script | Responsibility |
|---|---|
| customer.gd | Customer movement and behaviour |
| customer_spawner.gd | Dynamic customer spawning |
| store_navigation.gd | Pathfinding and navigation |
| store_props.gd | Supermarket furniture |
| checkout.gd | Checkout coordination |
| checkout_customers.gd | Customer checkout management |
| checkout_interaction.gd | Player interactions |
| checkout_items.gd | Item processing and procedural audio |
| grocery_item.gd | Individual grocery behaviour |
| product_catalogue.gd | Product information and pricing |
| shift_manager.gd | Shift progression and scoring |
| high_scores.gd | Persistent leaderboard |
| game_audio.gd | Audio management |
| pause_menu.gd | Pause and settings |
| main_menu.gd | Main menu and navigation |
| scene_polish.gd | Scene transitions |

## How to Play

1. Start a new supermarket shift.
2. Select a waiting customer.
3. Drag groceries across the scanner.
4. Tap or click scanned items to bag them.
5. Complete the cash or card payment.
6. Serve as many customers as possible.
7. Beat your previous high score.

## Platform Support

| Platform | Build Format | Status |
|---|---|---|
| Windows | EXE + PCK | Tested |
| Web | HTML5 / WebAssembly | Tested |
| Android | Signed APK | Tested |

## Screenshots

| Main Menu | Supermarket |
|---|---|
| ![Main Menu](docs/screenshots/Main%20Menu.png) | ![Supermarket](docs/screenshots/Supermarket.png) |

| Scanning and Bagging | Payment System |
|---|---|
| ![Checkout](docs/screenshots/Scanning%20and%20Bagging.png) | ![Payment](docs/screenshots/Payment%20System.png) |

| Shift Results | Leaderboard |
|---|---|
| ![Shift Results](docs/screenshots/Shift%20Result.png) | ![Leaderboard](docs/screenshots/Leaderboard.png) |

## Play the Game

**[Play or download Cashier Chaos](https://ayuxh.itch.io/cashier-chaos)**

- Play instantly in your browser.
- Download the Windows 64-bit version.
- Download the Android APK package.
- Free to play.

## Running the Source Project

Certain third-party assets are intentionally excluded from this repository to comply with their redistribution licenses.

Obtain the original asset packs from their respective creators:

| Asset Pack | Required Destination |
|---|---|
| Gridwright Modern Shops & Stores - Free Sample | assets/sprites/environment/ |
| Pixel Townsfolk | assets/sprites/characters/PixelTownsfolk/ |

Preserve the original folder structure and filenames.

After restoring the assets:

1. Install Godot Engine 4.7.2.
2. Import project.godot.
3. Allow Godot to import the assets.
4. Press F5 to launch the game.

Private signing credentials and platform-specific export presets are intentionally excluded.

## Development Highlights

- Modular gameplay programming
- Autonomous NPC behaviour
- Grid-based pathfinding
- Dynamic queue management
- Interactive UI systems
- Gameplay state management
- Procedural audio synthesis
- Persistent local storage
- Cross-platform deployment
- Release testing and packaging
- Third-party asset license compliance

## Credits

**Game Development:** Ayush Shaharkar

**Art by Gridwright**  
https://gridwrightstudio.itch.io

**Pixel Townsfolk:** Anemon Creative

**Pixel Mart:** ghostpixxells  
https://ghostpixxells.itch.io/pixel-mart  
License: CC0 1.0 Universal

**Game Engine:** Godot Engine  
https://godotengine.org/

AI-assisted tools were used for programming assistance and selected custom artwork and audio assets.

## Licensing

Third-party assets remain subject to their respective licenses.

Restricted artwork is not redistributed in this source repository.

Finished game distributions include relevant third-party license and copyright notices.

No general open-source license is granted for the original game source code.

## Developer

**Ayush Shaharkar**

Game Developer | Gameplay Programmer

GitHub: [Ayuxh12](https://github.com/Ayuxh12)

---

*Scan fast. Stay accurate. Survive the rush.*



