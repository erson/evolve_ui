# evolve_ui

Self-Evolving Native GUI Application built with Zig + Win32 + NVIDIA DeepSeek AI

## Features

- **Real-time AI Evolution**: UI transforms every 8 seconds based on AI suggestions
- **8 Different App Types**: Calculator, Todo List, Timer, Color Picker, Unit Converter, Password Generator, Note Pad, Tic-Tac-Toe
- **Dynamic Theming**: Colors and layouts change with each evolution
- **Double Buffering**: Flicker-free rendering
- **Pure Native**: No HTML, no web views - pure Win32 GDI

## Tech Stack

- **Language**: Zig 0.14.1
- **GUI**: Win32 API (GDI)
- **AI**: NVIDIA DeepSeek API (deepseek-ai/deepseek-v3.2)

## Build & Run

```bash
cd native_gui
..\zig-x86_64-windows-0.14.1\zig.exe build run
```

## How It Works

1. App starts as a Calculator
2. Every 8 seconds, it sends a request to NVIDIA DeepSeek API
3. AI suggests a new app type
4. UI completely transforms: layout, colors, buttons, functionality
5. Process repeats infinitely

## App Types

| Type | Description |
|------|-------------|
| Calculator | Basic calculator with grid layout |
| Todo List | Task management with vertical layout |
| Timer | Countdown timer with centered layout |
| Color Picker | Color selection with dashboard layout |
| Unit Converter | Unit conversion with horizontal layout |
| Password Generator | Secure password generation |
| Note Pad | Simple text notes with sidebar layout |
| Tic-Tac-Toe | Classic game with grid layout |

## License

MIT
