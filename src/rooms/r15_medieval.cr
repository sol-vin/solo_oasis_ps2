# AUTO-GENERATED COV1 ROOM OVERLAY: [R15] medieval
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(4.0625_f32, 0.0_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      15,
      "r15_medieval",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.0_f32, -1.87106_f32, 0.0_f32, 4.638_f32, 3.198_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 52, 24, 539, 24, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R15 medieval"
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
    debug_puts "[ROOM] UNLOADED R15 medieval"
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
