# AUTO-GENERATED COV1 ROOM OVERLAY: [R04] pineapple
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r04_pineapple_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::PineappleLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::PINEAPPLE,
      "r04_pineapple",
      Vector3.new(32.48741_f32, -20.24_f32, -0.02618_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    load_room_font!(true)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "Your soul was lonely and impossible,\nlike a pine tree growing apples", "", "", 0.5_f32, 24, 38, 396, 88, 180, 110, 280, 220, 44, 42, 358, 80, 23, TextAlign::Left, false)
    lg = SoloOasis::PineappleLogic.new(self)
    lg.spawn_apple(4.43638_f32, -20.41526_f32, 0.50058_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST)
    lg.spawn_apple(4.43638_f32, -19.72371_f32, -0.17634_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 1)
    lg.spawn_apple(2.81593_f32, -21.47855_f32, -3.48442_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 2)
    lg.spawn_apple(-1.5393_f32, -21.47855_f32, -3.48442_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 3)
    lg.spawn_apple(-3.23093_f32, -20.70428_f32, 2.54681_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 4)
    lg.spawn_apple(2.44191_f32, -21.5343_f32, 2.54681_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 5)
    lg.spawn_apple(2.44191_f32, -20.82768_f32, 0.06939_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 6)
    lg.spawn_apple(2.70892_f32, -21.59634_f32, -1.39591_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 7)
    lg.spawn_apple(-1.72598_f32, -21.59634_f32, -2.22042_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 8)
    lg.spawn_apple(-1.72598_f32, -20.87322_f32, 0.54392_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 9)
    lg.spawn_apple(-3.00198_f32, -19.76107_f32, -1.5138_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 10)
    lg.spawn_apple(-1.69977_f32, -20.02391_f32, -0.29159_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 11)
    lg.spawn_apple(-0.55306_f32, -18.57532_f32, -3.08784_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 12)
    lg.spawn_apple(2.02837_f32, -19.76146_f32, -2.81704_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 13)
    lg.spawn_apple(2.29629_f32, -19.9736_f32, -1.42568_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 14)
    lg.spawn_apple(2.29629_f32, -18.5212_f32, 1.37_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 15)
    lg.spawn_apple(3.12597_f32, -18.3184_f32, 1.23887_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 16)
    lg.spawn_apple(0.42474_f32, -18.3184_f32, 2.13264_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 17)
    lg.spawn_apple(-0.14237_f32, -19.57259_f32, 2.62006_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 18)
    lg.spawn_apple(-0.56601_f32, -19.84172_f32, 0.72071_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 19)
    lg.spawn_apple(-1.28773_f32, -19.30582_f32, 3.49532_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 20)
    lg.spawn_apple(-1.28773_f32, -18.20611_f32, 2.49854_f32, SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + 21)
    @logic = lg
    start_music!
    debug_puts "[ROOM] MOUNTED R04 pineapple"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_3d_extra : Nil
    if lg = @logic
      lg.draw_3d_extra
    end
    nil
  end

  def draw_2d_before_hud : Nil
    if lg = @logic
      lg.draw_2d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R04 pineapple"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
