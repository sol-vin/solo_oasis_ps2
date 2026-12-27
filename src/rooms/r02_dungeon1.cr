# AUTO-GENERATED COV1 ROOM OVERLAY: [R02] dungeon1
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::Dungeon1Logic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(8.125_f32, -9.5_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      2,
      "r02_dungeon1",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.load_room_font!(true)
    b.add_sprite("sp00.cbt", 0.0_f32, -9.6_f32, 0.0_f32, 1.0_f32, 2.5_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 147, 71, 346, 113, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    lg = SoloOasis::Dungeon1Logic.new(b)
    lg.add_eye(0.0_f32, -9.58225_f32, 12.45019_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(-4.73949_f32, -7.97803_f32, 12.45019_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(0.60174_f32, -11.56473_f32, 12.45019_f32, 0.32_f32, 0.32_f32, 0.0_f32)
    lg.add_eye(-2.06416_f32, -11.50629_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-2.06416_f32, -8.18112_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-0.75947_f32, -6.99327_f32, 12.45019_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(-12.43024_f32, -9.58225_f32, 0.20851_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.36931_f32, -7.97803_f32, -4.51295_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.36931_f32, -10.36519_f32, -3.74543_f32, 0.8_f32, 0.8_f32, 1.5708_f32)
    lg.add_eye(-12.3899_f32, -11.56473_f32, 0.80795_f32, 0.32_f32, 0.32_f32, 1.5708_f32)
    lg.add_eye(-12.15755_f32, -11.50629_f32, -1.8478_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-12.30404_f32, -8.18112_f32, -1.8478_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-12.27126_f32, -6.99327_f32, -0.54808_f32, 0.24_f32, 0.24_f32, 1.5708_f32)
    lg.add_eye(-0.47543_f32, -9.95544_f32, -12.4516_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(4.24602_f32, -8.35121_f32, -12.39066_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(3.39149_f32, -10.34059_f32, -12.39066_f32, 0.8_f32, 0.8_f32, 0.0_f32)
    lg.add_eye(-1.07488_f32, -11.93791_f32, -12.41125_f32, 0.32_f32, 0.32_f32, 0.0_f32)
    lg.add_eye(1.58087_f32, -11.87948_f32, -12.1789_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(1.58087_f32, -6.3428_f32, -12.3254_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(3.29398_f32, -7.26628_f32, -12.3254_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(0.28115_f32, -7.36645_f32, -12.29262_f32, 0.24_f32, 0.24_f32, 0.0_f32)
    lg.add_eye(12.48741_f32, -8.41862_f32, 1.7736_f32, 0.8_f32, 0.8_f32, -1.5708_f32)
    lg.add_eye(12.42648_f32, -9.02719_f32, 3.50909_f32, 0.48_f32, 0.48_f32, -1.5708_f32)
    lg.add_eye(12.42648_f32, -10.34059_f32, 3.59202_f32, 0.8_f32, 0.8_f32, -1.5708_f32)
    lg.add_eye(12.44706_f32, -9.69903_f32, -0.87435_f32, 0.32_f32, 0.32_f32, -1.5708_f32)
    lg.add_eye(12.21472_f32, -10.42441_f32, 0.67898_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.36121_f32, -6.3428_f32, 1.7814_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.36121_f32, -7.26628_f32, 3.4945_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    lg.add_eye(12.32842_f32, -7.36645_f32, 0.48168_f32, 0.24_f32, 0.24_f32, -1.5708_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R02 dungeon1"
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
      if lg = @@logic
        lg.draw_3d_extra
      end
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
    debug_puts "[ROOM] UNLOADED R02 dungeon1"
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
