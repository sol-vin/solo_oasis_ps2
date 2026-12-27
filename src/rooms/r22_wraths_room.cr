# AUTO-GENERATED COV1 ROOM OVERLAY: [R22] wraths_room
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(3.25_f32, 0.5_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      22,
      "r22_wraths_room",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.load_room_font!(true)
    b.add_sprite("sp00.cbt", -2.49944_f32, -1.48117_f32, 0.0_f32, 10.125_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -4.92615_f32, -1.48117_f32, 0.0_f32, 10.125_f32, 2.025_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 0.1128_f32, -2.08105_f32, 2.23612_f32, 0.82012_f32, 0.82012_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp03.cbt", -0.28588_f32, -2.08105_f32, -2.59322_f32, 0.43139_f32, 0.72171_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp04.cbt", 3.23203_f32, -2.08105_f32, -3.08638_f32, 0.31329_f32, 0.25096_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp05.cbt", 3.06768_f32, -2.08105_f32, 3.59164_f32, 0.62986_f32, 0.72007_f32, 2, -3.14159_f32, 0.0_f32, 0.0_f32, 255)
    b.add_zone(10, "", "", "Rest In Peace\nWrath\nJune 27/2026", "", "", 1.0_f32, 180, 110, 280, 220, 180, 110, 280, 220, 272, 319, 97, 62, 16, 1, false)
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R22 wraths_room"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      Citrine.end_mode_3d
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R22 wraths_room"
    1
  end
end

def __ovl_init(ipc_addr : UInt32) : Int32
  RoomOverlayHost.init(ipc_addr)
end

def __ovl_step : Int32
  RoomOverlayHost.step
end

def __ovl_draw : Int32
  RoomOverlayHost.draw
end

def __ovl_shutdown : Int32
  RoomOverlayHost.shutdown
end
