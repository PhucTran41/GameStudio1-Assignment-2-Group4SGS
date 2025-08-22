[![Review Assignment Due Date](https://classroom.github.com/assets/deadline-readme-button-22041afd0340ce965d47ae6ef1cefeee28c7c493a6346c4f15d667ab976d596c.svg)](https://classroom.github.com/a/TQhqUj7e)
[![Open in Codespaces](https://classroom.github.com/assets/launch-codespace-2972f46106e565e64193e422d61a12cf1da4916b45550586e14ef0a7c637dd04.svg)](https://classroom.github.com/open-in-codespaces?assignment_repo_id=19888446)

# 2D Fantasy Shoot 'Em Up Game - Group 4 - SGS

**COSC3072/COSC3073 Games Studio 1 - Assessment 2**

A vertical scrolling shoot 'em up game developed in Godot Engine featuring fantasy themes, boss battles, and parallax scrolling backgrounds.

## Team Members
- ** Tran Phan Hoang Phuc** (s3929597)
- ** Nguyen Doan Trung Truc** (s3974820)
- ** Nguyen Vo Truong Toan** (s3979056) 

## How to Run the Game

### Quick Start (For Assessment)
1. Clone this repository
2. Navigate to the `A2_Submission` folder in the main branch
3. Run the executable file (.exe)
4. No additional software or setup required

### System Requirements
- **Platform**: Windows (executable provided)
- **No Godot installation required** for assessment testing

### Controls
- **Arrow Keys**: Player movement (↑↓←→)
- **Space**: Toggle shooting on/off
- **Shift**: Dash ability
- **ESC**: Pause game

### Pet Abilities (when unlocked)
- **Z**: Activate Dragon (explosive rounds)
- **X**: Activate Phoenix (3-way piercing shots)
- **C**: Activate Unicorn/Horse (rapid fire)

## Project Overview

A fantasy-themed vertical shooter where players control a knight fighting through three distinct environments. The game features progressive difficulty, unique boss encounters, and a pet ability system.

### Game Features
- **Story Mode**: 3 consecutive rounds with unique bosses
- **Endless Mode**: Replay any unlocked round indefinitely  
- **Pet System**: Phoenix, Dragon, and Horse abilities with cooldowns
- **Boss Encounters**: Multi-phase battles with unique mechanics
- **Parallax Scrolling**: Environment-specific background systems

## Game Mechanics

### Power-Up System
| Pet | Activation | Effect | Duration | Special Properties |
|-----|------------|--------|----------|-------------------|
| Dragon | Z | Explosive rounds | 20 sec | Area damage, increased enemy spawn |
| Phoenix | X | 3-way piercing shots | 20 sec | Heal on kill, lose 0.5 HP/sec |
| Horse | C | Rapid fire | 15 sec | 2x fire rate, reduced movement speed |

### Boss Encounters
- **Round 1**: Plant Boss (80 HP) - Multi-entity design with healing mechanics
- **Round 2**: Kraken (100 HP) - Tentacle subsystems and slowing attacks  
- **Round 3**: Dark Angel - Multi-phase supernatural attacks

## Development Information

### Technical Requirements (For Development)
- **Engine**: Godot 4.4.1 or higher
- **Platform**: Windows/macOS/Linux

### Project Structure
```
├── A2_Submission/     # Executable for assessment
├── scene/
│   ├── scripts/       # Core game logic
│   ├── round_1.tscn  # Grassland environment
│   ├── round_2.tscn  # Ocean environment  
│   ├── round_3.tscn  # Sky environment
│   └── *.tscn        # Boss and entity scenes
├── PNG/              # Sprite assets and textures
└── Sound/           # Audio assets
```

### Key Technical Implementations
- **Parallax Scrolling**: Multi-layer backgrounds with varying motion scales
- **Boss State Management**: Centralized transition systems with await sequencing
- **Modular Design**: Reusable components for enemies, projectiles, and abilities
- **Performance Optimization**: 60 FPS maintained across all game modes

## Assessment Deliverables

- ✅ Playable 2D game executable (A2_Submission folder)
- ✅ Design document (included in repository)
- ✅ Video presentation ([YouTube](https://youtu.be/TczpIG7DxEs))
- ✅ Source code repository with full project files

## Development Timeline

Project developed over 4 weeks with parallel development across art, programming, and system design tracks.

---

*Submitted for COSC3072/COSC3073 Games Studio 1 - Assessment 2*  
*Due: August 22nd, 2025*
