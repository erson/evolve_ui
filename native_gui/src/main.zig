const std = @import("std");
const windows = std.os.windows;

// ============================================================================
// Self-Evolving Application - Complete UI Transformation
// Pure Zig + Win32 + Double Buffering + Radical Evolution
// ============================================================================

const WINDOW_WIDTH = 1100;
const WINDOW_HEIGHT = 750;

// API Configuration - NVIDIA DeepSeek
// Set NVIDIA_API_KEY environment variable or replace with your key
const API_KEY = "YOUR_NVIDIA_API_KEY_HERE"; // Replace with your API key
const MODEL = "deepseek-ai/deepseek-v3.2";
const API_URL = "https://integrate.api.nvidia.com/v1/chat/completions";

// Colors
const Color = struct {
    r: u8, g: u8, b: u8,
    fn toGDI(self: Color) u32 {
        return @as(u32, self.r) | (@as(u32, self.g) << 8) | (@as(u32, self.b) << 16);
    }
};

// Application Types - What the app can become
const AppType = enum {
    calculator,
    todo_list,
    timer,
    color_picker,
    unit_converter,
    password_gen,
    note_pad,
    weather_app,
    music_player,
    game,
};

// Layout Types
const LayoutType = enum {
    grid,
    vertical,
    horizontal,
    centered,
    sidebar,
    dashboard,
};

// Button
const Button = struct {
    x: i32, y: i32, w: i32, h: i32,
    label: [32]u8 = [_]u8{0} ** 32,
    label_len: usize = 0,
    color: Color = .{ .r = 60, .g = 60, .b = 100 },
    text_color: Color = .{ .r = 255, .g = 255, .b = 255 },
    action_id: u32 = 0,
    
    fn init(x: i32, y: i32, w: i32, h: i32, label: []const u8, action: u32) Button {
        var btn = Button{ .x = x, .y = y, .w = w, .h = h, .action_id = action };
        btn.label_len = @min(label.len, 31);
        @memcpy(btn.label[0..btn.label_len], label[0..btn.label_len]);
        return btn;
    }
};

// App State
const AppState = struct {
    // Current app type
    app_type: AppType = .calculator,
    layout: LayoutType = .grid,
    
    // Theme
    bg_color: Color = .{ .r = 20, .g = 20, .b = 40 },
    panel_color: Color = .{ .r = 35, .g = 35, .b = 65 },
    accent_color: Color = .{ .r = 0, .g = 200, .b = 180 },
    text_color: Color = .{ .r = 255, .g = 255, .b = 255 },
    
    // Title
    title: [64]u8 = [_]u8{0} ** 64,
    title_len: usize = 0,
    
    // Display/Content
    display: [256]u8 = [_]u8{0} ** 256,
    display_len: usize = 0,
    
    // Buttons
    buttons: [30]Button = undefined,
    button_count: usize = 0,
    hover_btn: ?usize = null,
    
    // Calculator state
    calc_value: f64 = 0,
    calc_stored: f64 = 0,
    calc_op: u8 = 0,
    calc_new: bool = true,
    
    // Todo state
    todos: [10][64]u8 = [_][64]u8{[_]u8{0} ** 64} ** 10,
    todo_count: usize = 0,
    
    // Timer state
    timer_seconds: i32 = 0,
    timer_running: bool = false,
    
    // Evolution
    evolution_count: u32 = 0,
    evolving: bool = false,
    evolution_timer: f32 = 0,
    
    // AI Response
    ai_response: [2048]u8 = [_]u8{0} ** 2048,
    ai_response_len: usize = 0,
    
    // Log
    log: [15][48]u8 = [_][48]u8{[_]u8{0} ** 48} ** 15,
    log_count: usize = 0,
    
    // Threading
    http_thread: ?std.Thread = null,
    response_ready: std.atomic.Value(bool) = std.atomic.Value(bool).init(false),
    allocator: std.mem.Allocator = undefined,
    
    fn init(alloc: std.mem.Allocator) AppState {
        var s = AppState{};
        s.allocator = alloc;
        s.setTitle("Self-Evolving App v1.0");
        s.setDisplay("0");
        s.setupCalculator();
        s.addLog("App initialized");
        s.addLog("Auto-evolving in 8s...");
        return s;
    }
    
    fn setTitle(self: *AppState, t: []const u8) void {
        @memset(&self.title, 0);
        self.title_len = @min(t.len, 63);
        @memcpy(self.title[0..self.title_len], t[0..self.title_len]);
    }
    
    fn setDisplay(self: *AppState, d: []const u8) void {
        @memset(&self.display, 0);
        self.display_len = @min(d.len, 255);
        @memcpy(self.display[0..self.display_len], d[0..self.display_len]);
    }
    
    fn addLog(self: *AppState, msg: []const u8) void {
        if (self.log_count < 15) {
            @memcpy(self.log[self.log_count][0..@min(msg.len, 47)], msg[0..@min(msg.len, 47)]);
            self.log_count += 1;
        } else {
            for (0..14) |i| self.log[i] = self.log[i + 1];
            @memset(&self.log[14], 0);
            @memcpy(self.log[14][0..@min(msg.len, 47)], msg[0..@min(msg.len, 47)]);
        }
    }
    
    fn clearButtons(self: *AppState) void {
        self.button_count = 0;
    }
    
    fn addButton(self: *AppState, x: i32, y: i32, w: i32, h: i32, label: []const u8, action: u32) void {
        if (self.button_count < 30) {
            self.buttons[self.button_count] = Button.init(x, y, w, h, label, action);
            self.buttons[self.button_count].color = self.panel_color;
            self.button_count += 1;
        }
    }
    
    // ========== APP SETUPS ==========
    
    fn setupCalculator(self: *AppState) void {
        self.clearButtons();
        self.app_type = .calculator;
        self.layout = .grid;
        self.setTitle("Calculator");
        self.setDisplay("0");
        
        const sx: i32 = 50;
        const sy: i32 = 180;
        const bw: i32 = 80;
        const bh: i32 = 55;
        const g: i32 = 10;
        
        // Row 1
        self.addButton(sx, sy, bw, bh, "C", 100);
        self.addButton(sx + bw + g, sy, bw, bh, "+/-", 101);
        self.addButton(sx + 2 * (bw + g), sy, bw, bh, "%", 102);
        self.addButton(sx + 3 * (bw + g), sy, bw, bh, "/", 14);
        
        // Row 2
        self.addButton(sx, sy + bh + g, bw, bh, "7", 7);
        self.addButton(sx + bw + g, sy + bh + g, bw, bh, "8", 8);
        self.addButton(sx + 2 * (bw + g), sy + bh + g, bw, bh, "9", 9);
        self.addButton(sx + 3 * (bw + g), sy + bh + g, bw, bh, "*", 13);
        
        // Row 3
        self.addButton(sx, sy + 2 * (bh + g), bw, bh, "4", 4);
        self.addButton(sx + bw + g, sy + 2 * (bh + g), bw, bh, "5", 5);
        self.addButton(sx + 2 * (bw + g), sy + 2 * (bh + g), bw, bh, "6", 6);
        self.addButton(sx + 3 * (bw + g), sy + 2 * (bh + g), bw, bh, "-", 12);
        
        // Row 4
        self.addButton(sx, sy + 3 * (bh + g), bw, bh, "1", 1);
        self.addButton(sx + bw + g, sy + 3 * (bh + g), bw, bh, "2", 2);
        self.addButton(sx + 2 * (bw + g), sy + 3 * (bh + g), bw, bh, "3", 3);
        self.addButton(sx + 3 * (bw + g), sy + 3 * (bh + g), bw, bh, "+", 11);
        
        // Row 5
        self.addButton(sx, sy + 4 * (bh + g), 2 * bw + g, bh, "0", 0);
        self.addButton(sx + 2 * (bw + g), sy + 4 * (bh + g), bw, bh, ".", 10);
        self.addButton(sx + 3 * (bw + g), sy + 4 * (bh + g), bw, bh, "=", 15);
        
        self.addLog("Mode: Calculator");
    }
    
    fn setupTodoList(self: *AppState) void {
        self.clearButtons();
        self.app_type = .todo_list;
        self.layout = .vertical;
        self.setTitle("Todo List");
        self.setDisplay("Your tasks:");
        
        self.addButton(50, 180, 150, 45, "Add Task", 200);
        self.addButton(210, 180, 150, 45, "Clear All", 201);
        self.addButton(50, 240, 150, 45, "Mark Done", 202);
        
        // Sample todos
        if (self.todo_count == 0) {
            @memcpy(self.todos[0][0..9], "Learn Zig");
            @memcpy(self.todos[1][0..8], "Build UI");
            @memcpy(self.todos[2][0..8], "Test app");
            self.todo_count = 3;
        }
        
        self.addLog("Mode: Todo List");
    }
    
    fn setupTimer(self: *AppState) void {
        self.clearButtons();
        self.app_type = .timer;
        self.layout = .centered;
        self.setTitle("Timer");
        self.setDisplay("00:00");
        
        self.addButton(100, 250, 120, 50, "Start", 300);
        self.addButton(230, 250, 120, 50, "Stop", 301);
        self.addButton(100, 310, 120, 50, "+1 min", 302);
        self.addButton(230, 310, 120, 50, "Reset", 303);
        
        self.addLog("Mode: Timer");
    }
    
    fn setupColorPicker(self: *AppState) void {
        self.clearButtons();
        self.app_type = .color_picker;
        self.layout = .dashboard;
        self.setTitle("Color Picker");
        self.setDisplay("#00C8B4");
        
        const colors = [_]struct { name: []const u8, r: u8, g: u8, b: u8 }{
            .{ .name = "Red", .r = 255, .g = 80, .b = 80 },
            .{ .name = "Green", .r = 80, .g = 255, .b = 120 },
            .{ .name = "Blue", .r = 80, .g = 150, .b = 255 },
            .{ .name = "Yellow", .r = 255, .g = 220, .b = 80 },
            .{ .name = "Purple", .r = 180, .g = 100, .b = 255 },
            .{ .name = "Cyan", .r = 80, .g = 220, .b = 220 },
            .{ .name = "Orange", .r = 255, .g = 160, .b = 80 },
            .{ .name = "Pink", .r = 255, .g = 150, .b = 200 },
        };
        
        var i: usize = 0;
        for (colors) |c| {
            const x: i32 = 50 + @as(i32, @intCast((i % 4) * 100));
            const y: i32 = 200 + @as(i32, @intCast((i / 4) * 70));
            self.addButton(x, y, 90, 60, c.name, @intCast(400 + i));
            self.buttons[self.button_count - 1].color = .{ .r = c.r, .g = c.g, .b = c.b };
            i += 1;
        }
        
        self.addLog("Mode: Color Picker");
    }
    
    fn setupUnitConverter(self: *AppState) void {
        self.clearButtons();
        self.app_type = .unit_converter;
        self.layout = .horizontal;
        self.setTitle("Unit Converter");
        self.setDisplay("1 km = 0.621 miles");
        
        self.addButton(50, 200, 130, 45, "km -> mi", 500);
        self.addButton(190, 200, 130, 45, "mi -> km", 501);
        self.addButton(50, 255, 130, 45, "C -> F", 502);
        self.addButton(190, 255, 130, 45, "F -> C", 503);
        self.addButton(50, 310, 130, 45, "kg -> lb", 504);
        self.addButton(190, 310, 130, 45, "lb -> kg", 505);
        
        self.addLog("Mode: Unit Converter");
    }
    
    fn setupPasswordGen(self: *AppState) void {
        self.clearButtons();
        self.app_type = .password_gen;
        self.layout = .centered;
        self.setTitle("Password Generator");
        self.setDisplay("Click Generate!");
        
        self.addButton(80, 220, 150, 50, "Generate", 600);
        self.addButton(240, 220, 150, 50, "Copy", 601);
        self.addButton(80, 280, 100, 40, "8 chars", 602);
        self.addButton(190, 280, 100, 40, "12 chars", 603);
        self.addButton(300, 280, 100, 40, "16 chars", 604);
        
        self.addLog("Mode: Password Gen");
    }
    
    fn setupNotePad(self: *AppState) void {
        self.clearButtons();
        self.app_type = .note_pad;
        self.layout = .sidebar;
        self.setTitle("Note Pad");
        self.setDisplay("Type your notes here...");
        
        self.addButton(50, 400, 100, 40, "New", 700);
        self.addButton(160, 400, 100, 40, "Save", 701);
        self.addButton(270, 400, 100, 40, "Clear", 702);
        
        self.addLog("Mode: Note Pad");
    }
    
    fn setupGame(self: *AppState) void {
        self.clearButtons();
        self.app_type = .game;
        self.layout = .grid;
        self.setTitle("Tic-Tac-Toe");
        self.setDisplay("Your turn: X");
        
        // 3x3 grid
        var i: usize = 0;
        while (i < 9) : (i += 1) {
            const x: i32 = 100 + @as(i32, @intCast((i % 3) * 90));
            const y: i32 = 200 + @as(i32, @intCast((i / 3) * 90));
            self.addButton(x, y, 80, 80, " ", @intCast(800 + i));
        }
        
        self.addButton(100, 480, 120, 40, "New Game", 810);
        
        self.addLog("Mode: Tic-Tac-Toe");
    }
    
    // ========== BUTTON HANDLER ==========
    
    fn handleButton(self: *AppState, idx: usize) void {
        if (idx >= self.button_count) return;
        const action = self.buttons[idx].action_id;
        
        switch (self.app_type) {
            .calculator => self.handleCalcButton(action),
            .todo_list => self.handleTodoButton(action),
            .timer => self.handleTimerButton(action),
            .color_picker => self.handleColorButton(action, idx),
            .unit_converter => self.handleUnitButton(action),
            .password_gen => self.handlePasswordButton(action),
            .note_pad => self.handleNoteButton(action),
            .game => self.handleGameButton(action, idx),
            else => {},
        }
    }
    
    fn handleCalcButton(self: *AppState, action: u32) void {
        if (action <= 9) { // Digit
            if (self.calc_new) {
                var buf: [2]u8 = undefined;
                buf[0] = @intCast('0' + action);
                self.setDisplay(buf[0..1]);
                self.calc_new = false;
            } else if (self.display_len < 15) {
                self.display[self.display_len] = @intCast('0' + action);
                self.display_len += 1;
            }
        } else if (action == 10) { // Decimal
            if (std.mem.indexOf(u8, self.display[0..self.display_len], ".") == null) {
                self.display[self.display_len] = '.';
                self.display_len += 1;
            }
        } else if (action >= 11 and action <= 14) { // Operators
            self.calcExecute();
            self.calc_op = switch (action) { 11 => '+', 12 => '-', 13 => '*', 14 => '/', else => 0 };
            self.calc_new = true;
        } else if (action == 15) { // Equals
            self.calcExecute();
            self.calc_op = 0;
        } else if (action == 100) { // Clear
            self.setDisplay("0");
            self.calc_value = 0;
            self.calc_stored = 0;
            self.calc_op = 0;
            self.calc_new = true;
        }
    }
    
    fn calcExecute(self: *AppState) void {
        const current = std.fmt.parseFloat(f64, self.display[0..self.display_len]) catch 0;
        if (self.calc_op != 0) {
            const result = switch (self.calc_op) {
                '+' => self.calc_stored + current,
                '-' => self.calc_stored - current,
                '*' => self.calc_stored * current,
                '/' => if (current != 0) self.calc_stored / current else 0,
                else => current,
            };
            var buf: [32]u8 = undefined;
            const s = std.fmt.bufPrint(&buf, "{d:.8}", .{result}) catch "0";
            var len = s.len;
            if (std.mem.indexOf(u8, s, ".")) |_| {
                while (len > 1 and s[len - 1] == '0') len -= 1;
                if (s[len - 1] == '.') len -= 1;
            }
            self.setDisplay(s[0..len]);
            self.calc_stored = result;
        } else {
            self.calc_stored = current;
        }
        self.calc_new = true;
    }
    
    fn handleTodoButton(self: *AppState, action: u32) void {
        if (action == 200 and self.todo_count < 10) {
            var buf: [32]u8 = undefined;
            const s = std.fmt.bufPrint(&buf, "Task #{d}", .{self.todo_count + 1}) catch "Task";
            @memcpy(self.todos[self.todo_count][0..s.len], s);
            self.todo_count += 1;
            self.addLog("Added new task");
        } else if (action == 201) {
            self.todo_count = 0;
            self.addLog("Cleared all tasks");
        }
    }
    
    fn handleTimerButton(self: *AppState, action: u32) void {
        if (action == 300) self.timer_running = true
        else if (action == 301) self.timer_running = false
        else if (action == 302) self.timer_seconds += 60
        else if (action == 303) { self.timer_seconds = 0; self.timer_running = false; }
        self.updateTimerDisplay();
    }
    
    fn updateTimerDisplay(self: *AppState) void {
        const mins = @divTrunc(self.timer_seconds, 60);
        const secs = @mod(self.timer_seconds, 60);
        var buf: [16]u8 = undefined;
        const s = std.fmt.bufPrint(&buf, "{d:0>2}:{d:0>2}", .{ mins, secs }) catch "00:00";
        self.setDisplay(s);
    }
    
    fn handleColorButton(self: *AppState, action: u32, idx: usize) void {
        if (action >= 400 and action < 410) {
            const c = self.buttons[idx].color;
            var buf: [16]u8 = undefined;
            const s = std.fmt.bufPrint(&buf, "#{X:0>2}{X:0>2}{X:0>2}", .{ c.r, c.g, c.b }) catch "#000000";
            self.setDisplay(s);
            self.accent_color = c;
        }
    }
    
    fn handleUnitButton(self: *AppState, action: u32) void {
        const conversions = [_][]const u8{
            "1 km = 0.621 miles",
            "1 mile = 1.609 km",
            "0C = 32F",
            "32F = 0C",
            "1 kg = 2.205 lb",
            "1 lb = 0.454 kg",
        };
        if (action >= 500 and action < 506) {
            self.setDisplay(conversions[action - 500]);
        }
    }
    
    fn handlePasswordButton(self: *AppState, action: u32) void {
        if (action == 600) {
            const chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#$%";
            var pwd: [20]u8 = undefined;
            var i: usize = 0;
            var seed: u64 = @intCast(std.time.milliTimestamp());
            while (i < 12) : (i += 1) {
                seed = seed *% 1103515245 +% 12345;
                pwd[i] = chars[@intCast((seed >> 16) % chars.len)];
            }
            self.setDisplay(pwd[0..12]);
            self.addLog("Password generated!");
        }
    }
    
    fn handleNoteButton(self: *AppState, action: u32) void {
        if (action == 702) {
            self.setDisplay("");
            self.addLog("Note cleared");
        }
    }
    
    fn handleGameButton(self: *AppState, action: u32, idx: usize) void {
        if (action >= 800 and action < 809) {
            if (self.buttons[idx].label[0] == ' ') {
                self.buttons[idx].label[0] = 'X';
                self.setDisplay("AI thinking...");
            }
        } else if (action == 810) {
            self.setupGame();
        }
    }
    
    // ========== UPDATE ==========
    
    fn update(self: *AppState, dt: f32) void {
        // Timer update
        if (self.app_type == .timer and self.timer_running and self.timer_seconds > 0) {
            self.timer_seconds -= 1;
            self.updateTimerDisplay();
        }
        
        // Auto evolution
        if (!self.evolving) {
            self.evolution_timer += dt;
            if (self.evolution_timer > 8.0) {
                self.evolution_timer = 0;
                self.startEvolution();
            }
        }
        
        // Check response
        if (self.response_ready.load(.acquire)) {
            self.applyEvolution();
            self.response_ready.store(false, .release);
        }
    }
    
    fn startEvolution(self: *AppState) void {
        if (self.evolving) return;
        self.evolving = true;
        self.addLog("Evolving with AI...");
        
        self.http_thread = std.Thread.spawn(.{}, evolutionThread, .{self}) catch {
            self.evolving = false;
            return;
        };
    }
    
    fn applyEvolution(self: *AppState) void {
        self.evolving = false;
        self.evolution_count += 1;
        
        const resp = self.ai_response[0..self.ai_response_len];
        
        // Determine new app type based on AI response
        if (std.mem.indexOf(u8, resp, "todo") != null or std.mem.indexOf(u8, resp, "task") != null) {
            self.setupTodoList();
            self.bg_color = .{ .r = 25, .g = 35, .b = 45 };
            self.accent_color = .{ .r = 100, .g = 200, .b = 255 };
        } else if (std.mem.indexOf(u8, resp, "timer") != null or std.mem.indexOf(u8, resp, "clock") != null) {
            self.setupTimer();
            self.bg_color = .{ .r = 15, .g = 25, .b = 35 };
            self.accent_color = .{ .r = 255, .g = 180, .b = 0 };
        } else if (std.mem.indexOf(u8, resp, "color") != null or std.mem.indexOf(u8, resp, "picker") != null) {
            self.setupColorPicker();
            self.bg_color = .{ .r = 30, .g = 20, .b = 40 };
            self.accent_color = .{ .r = 255, .g = 100, .b = 200 };
        } else if (std.mem.indexOf(u8, resp, "unit") != null or std.mem.indexOf(u8, resp, "convert") != null) {
            self.setupUnitConverter();
            self.bg_color = .{ .r = 20, .g = 30, .b = 25 };
            self.accent_color = .{ .r = 100, .g = 255, .b = 150 };
        } else if (std.mem.indexOf(u8, resp, "password") != null or std.mem.indexOf(u8, resp, "secure") != null) {
            self.setupPasswordGen();
            self.bg_color = .{ .r = 35, .g = 25, .b = 25 };
            self.accent_color = .{ .r = 255, .g = 100, .b = 100 };
        } else if (std.mem.indexOf(u8, resp, "note") != null or std.mem.indexOf(u8, resp, "text") != null) {
            self.setupNotePad();
            self.bg_color = .{ .r = 40, .g = 35, .b = 25 };
            self.accent_color = .{ .r = 255, .g = 220, .b = 100 };
        } else if (std.mem.indexOf(u8, resp, "game") != null or std.mem.indexOf(u8, resp, "play") != null) {
            self.setupGame();
            self.bg_color = .{ .r = 25, .g = 20, .b = 40 };
            self.accent_color = .{ .r = 200, .g = 100, .b = 255 };
        } else {
            // Cycle through apps
            const apps = [_]*const fn (*AppState) void{
                setupCalculator, setupTodoList, setupTimer, setupColorPicker,
                setupUnitConverter, setupPasswordGen, setupNotePad, setupGame,
            };
            apps[self.evolution_count % apps.len](self);
            
            // Random colors
            const colors = [_]Color{
                .{ .r = 0, .g = 200, .b = 180 },
                .{ .r = 255, .g = 150, .b = 100 },
                .{ .r = 150, .g = 100, .b = 255 },
                .{ .r = 100, .g = 255, .b = 150 },
                .{ .r = 255, .g = 200, .b = 100 },
                .{ .r = 255, .g = 100, .b = 150 },
            };
            self.accent_color = colors[self.evolution_count % colors.len];
        }
        
        self.panel_color = .{
            .r = @min(255, self.bg_color.r + 20),
            .g = @min(255, self.bg_color.g + 20),
            .b = @min(255, self.bg_color.b + 20),
        };
        
        var buf: [48]u8 = undefined;
        const msg = std.fmt.bufPrint(&buf, "Evolution #{d}: {s}", .{ self.evolution_count, @tagName(self.app_type) }) catch "Evolved!";
        self.addLog(msg);
    }
};

var state: AppState = undefined;
var hwnd_global: ?windows.HWND = null;
var gpa: std.heap.GeneralPurposeAllocator(.{}) = .{};
var back_buffer: ?windows.HDC = null;
var back_bitmap: ?*anyopaque = null;

fn evolutionThread(s: *AppState) void {
    const allocator = gpa.allocator();
    var client = std.http.Client{ .allocator = allocator };
    defer client.deinit();
    
    // Build prompt
    var prompt_buf: [512]u8 = undefined;
    const prompt = std.fmt.bufPrint(&prompt_buf,
        "You are evolving an app. Current: {s}. Evolution #{d}. " ++
        "Suggest a DIFFERENT app type. Options: todo list, timer, color picker, " ++
        "unit converter, password generator, note pad, game. " ++
        "Reply with ONLY the app name, nothing else.",
        .{ @tagName(s.app_type), s.evolution_count }
    ) catch "Suggest an app type";
    
    // Build request body
    var body_buf: [1024]u8 = undefined;
    const body = std.fmt.bufPrint(&body_buf,
        \\{{"model":"{s}","messages":[{{"role":"user","content":"{s}"}}],"max_tokens":50}}
    , .{ MODEL, prompt }) catch {
        @memcpy(s.ai_response[0..18], "API request failed");
        s.ai_response_len = 18;
        s.response_ready.store(true, .release);
        return;
    };
    
    // Parse URI - NVIDIA DeepSeek API
    const uri = std.Uri.parse(API_URL) catch {
        @memcpy(s.ai_response[0..15], "Invalid API URL");
        s.ai_response_len = 15;
        s.response_ready.store(true, .release);
        return;
    };
    
    var response_storage = std.ArrayList(u8).init(allocator);
    defer response_storage.deinit();
    
    // Make HTTP request
    const result = client.fetch(.{
        .location = .{ .uri = uri },
        .method = .POST,
        .headers = .{
            .content_type = .{ .override = "application/json" },
            .authorization = .{ .override = "Bearer " ++ API_KEY },
        },
        .payload = body,
        .response_storage = .{ .dynamic = &response_storage },
    });
    
    if (result) |_| {
        const resp = response_storage.items;
        std.debug.print("API Response ({d} bytes): {s}\n", .{resp.len, resp[0..@min(resp.len, 500)]});
        
        // Try to find content in response
        // Format: "content":"..." or "content": "..."
        var content_found = false;
        
        // Try format: "content":"
        if (std.mem.indexOf(u8, resp, "\"content\":\"")) |start| {
            const cs = start + 11;
            if (std.mem.indexOfPos(u8, resp, cs, "\"")) |end| {
                @memset(&s.ai_response, 0);
                s.ai_response_len = @min(end - cs, 2047);
                @memcpy(s.ai_response[0..s.ai_response_len], resp[cs..end]);
                content_found = true;
                std.debug.print("Parsed content: {s}\n", .{s.ai_response[0..s.ai_response_len]});
            }
        }
        
        // Try format: "content": " (with space)
        if (!content_found) {
            if (std.mem.indexOf(u8, resp, "\"content\": \"")) |start| {
                const cs = start + 12;
                if (std.mem.indexOfPos(u8, resp, cs, "\"")) |end| {
                    @memset(&s.ai_response, 0);
                    s.ai_response_len = @min(end - cs, 2047);
                    @memcpy(s.ai_response[0..s.ai_response_len], resp[cs..end]);
                    content_found = true;
                    std.debug.print("Parsed content (alt): {s}\n", .{s.ai_response[0..s.ai_response_len]});
                }
            }
        }
        
        // Try to find "text" field (some APIs use this)
        if (!content_found) {
            if (std.mem.indexOf(u8, resp, "\"text\":\"")) |start| {
                const cs = start + 8;
                if (std.mem.indexOfPos(u8, resp, cs, "\"")) |end| {
                    @memset(&s.ai_response, 0);
                    s.ai_response_len = @min(end - cs, 2047);
                    @memcpy(s.ai_response[0..s.ai_response_len], resp[cs..end]);
                    content_found = true;
                }
            }
        }
        
        // Check for error in response
        if (!content_found) {
            if (std.mem.indexOf(u8, resp, "rate_limit")) |_| {
                @memcpy(s.ai_response[0..10], "Rate limit");
                s.ai_response_len = 10;
                // Don't evolve on rate limit - keep current app
                s.response_ready.store(true, .release);
                return;
            } else if (std.mem.indexOf(u8, resp, "\"error\"")) |_| {
                @memcpy(s.ai_response[0..9], "API Error");
                s.ai_response_len = 9;
            } else if (resp.len > 0) {
                // Store raw response for debugging
                @memset(&s.ai_response, 0);
                s.ai_response_len = @min(resp.len, 200);
                @memcpy(s.ai_response[0..s.ai_response_len], resp[0..s.ai_response_len]);
            } else {
                @memcpy(s.ai_response[0..14], "Empty response");
                s.ai_response_len = 14;
            }
        }
    } else |err| {
        std.debug.print("HTTP Error: {}\n", .{err});
        @memcpy(s.ai_response[0..17], "Connection failed");
        s.ai_response_len = 17;
    }
    
    s.response_ready.store(true, .release);
}

// Win32
const WNDCLASSEXW = extern struct {
    cbSize: u32 = @sizeOf(WNDCLASSEXW), style: u32 = 0,
    lpfnWndProc: *const fn (?windows.HWND, u32, usize, isize) callconv(windows.WINAPI) isize = undefined,
    cbClsExtra: i32 = 0, cbWndExtra: i32 = 0, hInstance: ?windows.HINSTANCE = null,
    hIcon: ?*anyopaque = null, hCursor: ?*anyopaque = null, hbrBackground: ?*anyopaque = null,
    lpszMenuName: ?[*:0]const u16 = null, lpszClassName: [*:0]const u16 = undefined, hIconSm: ?*anyopaque = null,
};
const MSG = extern struct { hwnd: ?windows.HWND, message: u32, wParam: usize, lParam: isize, time: u32, pt: extern struct { x: i32, y: i32 } };
const PAINTSTRUCT = extern struct { hdc: ?windows.HDC, fErase: i32, rcPaint: RECT, fRestore: i32, fIncUpdate: i32, rgbReserved: [32]u8 };
const RECT = extern struct { left: i32, top: i32, right: i32, bottom: i32 };

extern "user32" fn RegisterClassExW(*const WNDCLASSEXW) callconv(windows.WINAPI) u16;
extern "user32" fn CreateWindowExW(u32, [*:0]const u16, [*:0]const u16, u32, i32, i32, i32, i32, ?windows.HWND, ?*anyopaque, ?windows.HINSTANCE, ?*anyopaque) callconv(windows.WINAPI) ?windows.HWND;
extern "user32" fn ShowWindow(?windows.HWND, i32) callconv(windows.WINAPI) i32;
extern "user32" fn UpdateWindow(?windows.HWND) callconv(windows.WINAPI) i32;
extern "user32" fn GetMessageW(*MSG, ?windows.HWND, u32, u32) callconv(windows.WINAPI) i32;
extern "user32" fn TranslateMessage(*const MSG) callconv(windows.WINAPI) i32;
extern "user32" fn DispatchMessageW(*const MSG) callconv(windows.WINAPI) isize;
extern "user32" fn DefWindowProcW(?windows.HWND, u32, usize, isize) callconv(windows.WINAPI) isize;
extern "user32" fn PostQuitMessage(i32) callconv(windows.WINAPI) void;
extern "user32" fn BeginPaint(?windows.HWND, *PAINTSTRUCT) callconv(windows.WINAPI) ?windows.HDC;
extern "user32" fn EndPaint(?windows.HWND, *const PAINTSTRUCT) callconv(windows.WINAPI) i32;
extern "user32" fn InvalidateRect(?windows.HWND, ?*const RECT, i32) callconv(windows.WINAPI) i32;
extern "user32" fn GetClientRect(?windows.HWND, *RECT) callconv(windows.WINAPI) i32;
extern "user32" fn LoadCursorW(?windows.HINSTANCE, ?*anyopaque) callconv(windows.WINAPI) ?*anyopaque;
extern "user32" fn SetTimer(?windows.HWND, usize, u32, ?*anyopaque) callconv(windows.WINAPI) usize;
extern "user32" fn SetWindowTextW(?windows.HWND, [*:0]const u16) callconv(windows.WINAPI) i32;
extern "gdi32" fn CreateSolidBrush(u32) callconv(windows.WINAPI) ?*anyopaque;
extern "gdi32" fn FillRect(?windows.HDC, *const RECT, ?*anyopaque) callconv(windows.WINAPI) i32;
extern "gdi32" fn DeleteObject(?*anyopaque) callconv(windows.WINAPI) i32;
extern "gdi32" fn SetBkMode(?windows.HDC, i32) callconv(windows.WINAPI) i32;
extern "gdi32" fn SetTextColor(?windows.HDC, u32) callconv(windows.WINAPI) u32;
extern "gdi32" fn TextOutW(?windows.HDC, i32, i32, [*]const u16, i32) callconv(windows.WINAPI) i32;
extern "gdi32" fn CreatePen(i32, i32, u32) callconv(windows.WINAPI) ?*anyopaque;
extern "gdi32" fn SelectObject(?windows.HDC, ?*anyopaque) callconv(windows.WINAPI) ?*anyopaque;
extern "gdi32" fn RoundRect(?windows.HDC, i32, i32, i32, i32, i32, i32) callconv(windows.WINAPI) i32;
extern "gdi32" fn CreateCompatibleDC(?windows.HDC) callconv(windows.WINAPI) ?windows.HDC;
extern "gdi32" fn CreateCompatibleBitmap(?windows.HDC, i32, i32) callconv(windows.WINAPI) ?*anyopaque;
extern "gdi32" fn BitBlt(?windows.HDC, i32, i32, i32, i32, ?windows.HDC, i32, i32, u32) callconv(windows.WINAPI) i32;
extern "gdi32" fn DeleteDC(?windows.HDC) callconv(windows.WINAPI) i32;
extern "kernel32" fn GetModuleHandleW(?[*:0]const u16) callconv(windows.WINAPI) ?windows.HINSTANCE;

fn drawText(hdc: ?windows.HDC, x: i32, y: i32, text: []const u8) void {
    var buf: [256]u16 = undefined;
    var i: usize = 0;
    for (text) |c| { if (i >= 255) break; buf[i] = c; i += 1; }
    _ = TextOutW(hdc, x, y, &buf, @intCast(i));
}

fn fillRect(hdc: ?windows.HDC, x: i32, y: i32, w: i32, h: i32, c: Color) void {
    const brush = CreateSolidBrush(c.toGDI());
    const rect = RECT{ .left = x, .top = y, .right = x + w, .bottom = y + h };
    _ = FillRect(hdc, &rect, brush);
    _ = DeleteObject(brush);
}

fn drawRoundRect(hdc: ?windows.HDC, x: i32, y: i32, w: i32, h: i32, r: i32, c: Color) void {
    const brush = CreateSolidBrush(c.toGDI());
    const pen = CreatePen(0, 1, c.toGDI());
    _ = SelectObject(hdc, brush);
    _ = SelectObject(hdc, pen);
    _ = RoundRect(hdc, x, y, x + w, y + h, r, r);
    _ = DeleteObject(brush);
    _ = DeleteObject(pen);
}

fn paint(hwnd: ?windows.HWND) void {
    var ps: PAINTSTRUCT = undefined;
    const hdc = BeginPaint(hwnd, &ps);
    var rect: RECT = undefined;
    _ = GetClientRect(hwnd, &rect);
    
    if (back_buffer == null) {
        back_buffer = CreateCompatibleDC(hdc);
        back_bitmap = CreateCompatibleBitmap(hdc, rect.right, rect.bottom);
        _ = SelectObject(back_buffer, back_bitmap);
    }
    
    const dc = back_buffer.?;
    
    // Background
    fillRect(dc, 0, 0, rect.right, rect.bottom, state.bg_color);
    
    _ = SetBkMode(dc, 1);
    
    // Title
    _ = SetTextColor(dc, state.accent_color.toGDI());
    drawText(dc, 50, 20, state.title[0..state.title_len]);
    
    // Evolution info
    const dim_color = Color{ .r = 120, .g = 120, .b = 140 };
    _ = SetTextColor(dc, dim_color.toGDI());
    var info_buf: [64]u8 = undefined;
    const info = std.fmt.bufPrint(&info_buf, "Evolution #{d} | Next in {d:.0}s", .{ state.evolution_count, 8.0 - state.evolution_timer }) catch "";
    drawText(dc, 50, 45, info);
    
    // Display panel
    drawRoundRect(dc, 45, 80, 400, 70, 12, state.panel_color);
    _ = SetTextColor(dc, state.text_color.toGDI());
    drawText(dc, 60, 105, state.display[0..state.display_len]);
    
    // Buttons
    for (0..state.button_count) |i| {
        const btn = state.buttons[i];
        const hover = state.hover_btn == i;
        var color = btn.color;
        if (hover) {
            color.r = @min(255, @as(u16, color.r) + 30);
            color.g = @min(255, @as(u16, color.g) + 30);
            color.b = @min(255, @as(u16, color.b) + 30);
        }
        drawRoundRect(dc, btn.x, btn.y, btn.w, btn.h, 10, color);
        
        _ = SetTextColor(dc, btn.text_color.toGDI());
        const tx = btn.x + @divTrunc(btn.w - @as(i32, @intCast(btn.label_len * 8)), 2);
        const ty = btn.y + @divTrunc(btn.h - 16, 2);
        drawText(dc, tx, ty, btn.label[0..btn.label_len]);
    }
    
    // Todo items (if todo app)
    if (state.app_type == .todo_list) {
        var y: i32 = 300;
        for (0..state.todo_count) |i| {
            var len: usize = 0;
            while (len < 64 and state.todos[i][len] != 0) len += 1;
            if (len > 0) {
                _ = SetTextColor(dc, state.text_color.toGDI());
                var todo_buf: [80]u8 = undefined;
                const todo = std.fmt.bufPrint(&todo_buf, "{d}. {s}", .{ i + 1, state.todos[i][0..len] }) catch "";
                drawText(dc, 60, y, todo);
                y += 25;
            }
        }
    }
    
    // AI Response panel
    drawRoundRect(dc, 500, 80, 280, 180, 10, state.panel_color);
    _ = SetTextColor(dc, state.accent_color.toGDI());
    drawText(dc, 515, 95, "AI Response:");
    const resp_color = Color{ .r = 150, .g = 150, .b = 170 };
    _ = SetTextColor(dc, resp_color.toGDI());
    
    var y: i32 = 120;
    var start: usize = 0;
    const resp = state.ai_response[0..state.ai_response_len];
    while (start < resp.len and y < 240) {
        const end = @min(start + 32, resp.len);
        drawText(dc, 515, y, resp[start..end]);
        start = end;
        y += 18;
    }
    
    // Log panel
    drawRoundRect(dc, 500, 280, 280, 400, 10, state.panel_color);
    _ = SetTextColor(dc, state.accent_color.toGDI());
    drawText(dc, 515, 295, "Activity Log:");
    const log_color = Color{ .r = 130, .g = 130, .b = 150 };
    _ = SetTextColor(dc, log_color.toGDI());
    
    var log_y: i32 = 320;
    for (0..state.log_count) |i| {
        var len: usize = 0;
        while (len < 48 and state.log[i][len] != 0) len += 1;
        if (len > 0) {
            drawText(dc, 515, log_y, state.log[i][0..len]);
            log_y += 18;
        }
    }
    
    _ = BitBlt(hdc, 0, 0, rect.right, rect.bottom, dc, 0, 0, 0x00CC0020);
    _ = EndPaint(hwnd, &ps);
}

fn hitTest(x: i32, y: i32) ?usize {
    for (0..state.button_count) |i| {
        const btn = state.buttons[i];
        if (x >= btn.x and x <= btn.x + btn.w and y >= btn.y and y <= btn.y + btn.h) return i;
    }
    return null;
}

fn windowProc(hwnd: ?windows.HWND, msg: u32, wp: usize, lp: isize) callconv(windows.WINAPI) isize {
    switch (msg) {
        0x0002 => { PostQuitMessage(0); return 0; },
        0x0014 => return 1,
        0x000F => { paint(hwnd); return 0; },
        0x0200 => { state.hover_btn = hitTest(@truncate(lp & 0xFFFF), @truncate((lp >> 16) & 0xFFFF)); return 0; },
        0x0201 => { if (hitTest(@truncate(lp & 0xFFFF), @truncate((lp >> 16) & 0xFFFF))) |idx| state.handleButton(idx); return 0; },
        0x0113 => { state.update(1.0); _ = InvalidateRect(hwnd, null, 0); return 0; },
        else => return DefWindowProcW(hwnd, msg, wp, lp),
    }
}

pub fn main() !void {
    const alloc = gpa.allocator();
    defer _ = gpa.deinit();
    
    state = AppState.init(alloc);
    
    const hInst = GetModuleHandleW(null);
    const cls = std.unicode.utf8ToUtf16LeStringLiteral("SelfEvolvingApp");
    
    var wc = WNDCLASSEXW{};
    wc.cbSize = @sizeOf(WNDCLASSEXW);
    wc.style = 0x0003;
    wc.lpfnWndProc = &windowProc;
    wc.hInstance = hInst;
    wc.hCursor = LoadCursorW(null, @ptrFromInt(32512));
    wc.lpszClassName = cls;
    
    _ = RegisterClassExW(&wc);
    
    hwnd_global = CreateWindowExW(0, cls, std.unicode.utf8ToUtf16LeStringLiteral("Self-Evolving App"),
        0x10CF0000, 80, 40, WINDOW_WIDTH, WINDOW_HEIGHT, null, null, hInst, null);
    
    _ = SetTimer(hwnd_global, 1, 1000, null);
    _ = ShowWindow(hwnd_global, 1);
    _ = UpdateWindow(hwnd_global);
    
    std.debug.print("\n=== Self-Evolving App Started ===\n", .{});
    std.debug.print("Using model: {s}\n", .{MODEL});
    std.debug.print("App will transform every 8 seconds!\n\n", .{});
    
    var msg: MSG = undefined;
    while (GetMessageW(&msg, null, 0, 0) > 0) {
        _ = TranslateMessage(&msg);
        _ = DispatchMessageW(&msg);
    }
}
