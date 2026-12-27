# AUTO-GENERATED COV1 ROOM OVERLAY: [R00] starting_room
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::StartingRoomLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(0.04085_f32, -4.4575_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      0,
      "r00_starting_room",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.load_room_font!(true)
    b.add_sprite("sp00.cbt", -2.94445_f32, -5.62113_f32, 11.80653_f32, 1.32_f32, 0.9_f32, 2, -3.14159_f32, 0.5_f32, 6.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.40647_f32, -5.6758_f32, -11.7922_f32, 2.308_f32, 1.732_f32, 2, -3.14159_f32, 0.5_f32, 6.0_f32, 255)
    b.add_sprite("sp02.cbt", -9.12707_f32, -5.99303_f32, 0.54192_f32, 2.308_f32, 1.732_f32, 2, 1.48353_f32, 0.5_f32, 6.0_f32, 255)
    b.add_sprite("sp03.cbt", 11.29825_f32, -6.20353_f32, -0.75319_f32, 2.308_f32, 1.732_f32, 2, 1.48353_f32, 0.5_f32, 6.0_f32, 255)
    b.add_zone(11, "ov0.cbt", "", "BEEF\n\nA HEARTY SELECTION OF ROOMS", "", "", 0.5_f32, 24, 69, 256, 181, 180, 110, 280, 220, 26, 102, 251, 113, 15, 1, true)
    b.add_zone(12, "ov1.cbt", "", "CHICKEN\n\nNOURISHING SOUPS \nWITH ADDED FLAVOR", "", "", 0.5_f32, 24, 69, 256, 181, 180, 110, 280, 220, 30, 84, 244, 151, 15, 1, true)
    b.add_zone(13, "ov2.cbt", "", "VEGGIE\n\nORIGINAL NOSTALIGIC FLAVOR", "", "", 0.5_f32, 24, 69, 256, 181, 180, 110, 280, 220, 36, 104, 232, 127, 15, 1, true)
    b.add_zone(14, "ov3.cbt", "", "POISONOUS MUSHROOM\n\nTHE LAST SOUP YOU'LL EVER EAT!", "", "", 0.5_f32, 24, 69, 256, 181, 180, 110, 280, 220, 27, 107, 247, 127, 15, 1, true)
    lg = SoloOasis::StartingRoomLogic.new(b)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R00 starting_room"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
      if lg = @@logic
        lg.step(dt)
      end
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      Citrine.end_mode_3d
      if lg = @@logic
        lg.draw_2d_extra
      end
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if lg = @@logic
      lg.free!
    end
    @@logic = nil
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R00 starting_room"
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
