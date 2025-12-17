const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Main executable - no external dependencies
    const exe = b.addExecutable(.{
        .name = "self_improving_gui",
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Link Windows system libraries
    exe.linkSystemLibrary("user32");
    exe.linkSystemLibrary("gdi32");
    exe.linkSystemLibrary("opengl32");
    exe.linkSystemLibrary("ws2_32");
    exe.linkSystemLibrary("shell32");
    exe.linkSystemLibrary("advapi32");
    exe.linkLibC();

    b.installArtifact(exe);

    // Run command
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run the self-improving GUI");
    run_step.dependOn(&run_cmd.step);
}
