# AUTO-GENERATED COV1 ROOM OVERLAY: [R08] dungeon2
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r08_dungeon2_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::Dungeon2Logic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::DUNGEON_2,
      "r08_dungeon2",
      Vector3.new(6.33256_f32, -9.5_f32, 0.0_f32),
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
    @clear_color = SoloOasis::Palette::DUNGEON2_WARM_HAZE
    enable_height_fog!(SoloOasis::Palette::DUNGEON2_WARM_HAZE, SoloOasis::Dungeon2Items::HEIGHT_FOG_Y_START, SoloOasis::Dungeon2Items::HEIGHT_FOG_Y_END)
    add_sprite("sp00.cbt", 0.0_f32, -9.6_f32, 0.0_f32, 1.0_f32, 2.5_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 171, 50, 297, 149, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    lg = SoloOasis::Dungeon2Logic.new(self)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST, "ct00.cbt", 9.2697_f32, -11.59469_f32, 8.43977_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 1, "ct00.cbt", 5.16844_f32, -11.59469_f32, -7.4315_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 2, "ct00.cbt", -1.69444_f32, -11.59469_f32, 3.75024_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 3, "ct00.cbt", -1.69444_f32, -11.59469_f32, -7.47531_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 4, "ct00.cbt", -9.80089_f32, -11.59469_f32, -9.47531_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 5, "ct00.cbt", -9.80089_f32, -11.59469_f32, -1.08163_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 6, "ct00.cbt", -9.80089_f32, -11.59469_f32, 9.72519_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 7, "ct00.cbt", -2.6171_f32, -11.59469_f32, 9.72519_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 8, "ct00.cbt", 3.80009_f32, -11.59469_f32, 9.72519_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 9, "ct00.cbt", 9.54265_f32, -11.59469_f32, -5.19288_f32, 1.6_f32, 1.6_f32, 200000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 10, "ct01.cbt", 5.23947_f32, -12.28317_f32, 0.43152_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 11, "ct01.cbt", 5.23947_f32, -12.28317_f32, 4.20688_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 12, "ct01.cbt", 9.16661_f32, -12.28317_f32, 4.20688_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 13, "ct01.cbt", 9.16661_f32, -12.28317_f32, -0.52839_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 14, "ct01.cbt", 9.16661_f32, -12.28317_f32, -4.03004_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 15, "ct01.cbt", 6.16661_f32, -12.28317_f32, -4.03004_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 16, "ct01.cbt", 6.16661_f32, -12.28317_f32, -7.12048_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 17, "ct01.cbt", 6.16661_f32, -12.28317_f32, -11.31658_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 18, "ct01.cbt", 8.85587_f32, -12.28317_f32, -11.31658_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 19, "ct01.cbt", 8.85587_f32, -12.28317_f32, -8.60022_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 20, "ct01.cbt", 0.85587_f32, -12.28317_f32, -8.60022_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 21, "ct01.cbt", 0.85587_f32, -12.28317_f32, -3.12359_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 22, "ct01.cbt", 3.39692_f32, -12.28317_f32, -5.03981_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 23, "ct01.cbt", -2.09311_f32, -12.28317_f32, -5.03981_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 24, "ct01.cbt", -7.97685_f32, -12.28317_f32, -1.88268_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 25, "ct01.cbt", -5.24631_f32, -12.28317_f32, -6.34546_f32, 0.7_f32, 0.35_f32, 50000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 26, "ct02.cbt", -5.24631_f32, -12.28317_f32, -2.44005_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 27, "ct02.cbt", -5.24631_f32, -12.28317_f32, 2.70319_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 28, "ct02.cbt", -8.4374_f32, -12.28317_f32, 2.70319_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 29, "ct02.cbt", -8.4374_f32, -12.28317_f32, 8.06824_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 30, "ct02.cbt", -5.38846_f32, -12.28317_f32, 8.06824_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 31, "ct02.cbt", -3.89211_f32, -12.28317_f32, 9.75236_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 32, "ct02.cbt", -2.11803_f32, -12.28317_f32, 6.76374_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 33, "ct02.cbt", 2.56079_f32, -12.28317_f32, 6.76374_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 34, "ct02.cbt", 2.56079_f32, -12.28317_f32, 10.07999_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 35, "ct02.cbt", 6.58442_f32, -12.28317_f32, 10.07999_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 36, "ct02.cbt", 6.58442_f32, -12.28317_f32, 4.07999_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 37, "ct02.cbt", 6.58442_f32, -12.28317_f32, -1.51905_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 38, "ct02.cbt", 3.18609_f32, -12.28317_f32, -1.51905_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 39, "ct02.cbt", 3.18609_f32, -12.28317_f32, 1.75293_f32, 0.25_f32, 0.34_f32, 5000)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 40, "ct03.cbt", -0.39769_f32, -12.28317_f32, -1.50542_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 41, "ct03.cbt", -0.39769_f32, -12.28317_f32, -0.37917_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 42, "ct03.cbt", 0.43633_f32, -12.28317_f32, -0.37917_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 43, "ct03.cbt", 0.43633_f32, -12.28317_f32, -1.34643_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 44, "ct03.cbt", 1.65032_f32, -12.28317_f32, -1.34643_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 45, "ct03.cbt", 1.65032_f32, -12.28317_f32, 0.18227_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 46, "ct03.cbt", 1.65032_f32, -12.28317_f32, 1.16009_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 47, "ct03.cbt", -0.34968_f32, -12.28317_f32, 1.16009_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 48, "ct03.cbt", -0.34968_f32, -12.28317_f32, 8.16009_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 49, "ct03.cbt", 5.65032_f32, -12.28317_f32, 8.16009_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 50, "ct03.cbt", 5.65032_f32, -12.28317_f32, 6.1127_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 51, "ct03.cbt", 9.13887_f32, -12.28317_f32, 6.1127_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 52, "ct03.cbt", 9.13887_f32, -12.28317_f32, -8.8873_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 53, "ct03.cbt", -2.63398_f32, -12.28317_f32, -8.8873_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 54, "ct03.cbt", -2.63398_f32, -12.28317_f32, -1.53172_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 55, "ct03.cbt", -5.57242_f32, -12.28317_f32, -0.13555_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 56, "ct03.cbt", -3.55756_f32, -12.28317_f32, -0.13555_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 57, "ct03.cbt", 3.43665_f32, -12.28317_f32, -0.13555_f32, 0.25_f32, 0.19_f32, 250)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 58, "ct04.cbt", 3.43665_f32, -12.28317_f32, 4.11675_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 59, "ct04.cbt", 2.43665_f32, -12.28317_f32, 4.11675_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 60, "ct04.cbt", 2.43665_f32, -12.28317_f32, 2.85405_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 61, "ct04.cbt", 0.89453_f32, -12.28317_f32, 2.85405_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 62, "ct04.cbt", 0.89453_f32, -12.28317_f32, -6.41428_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 63, "ct04.cbt", -0.94711_f32, -12.28317_f32, -6.41428_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 64, "ct04.cbt", -0.94711_f32, -12.28317_f32, -3.28131_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 65, "ct04.cbt", -4.42566_f32, -12.28317_f32, -3.28131_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 66, "ct04.cbt", -4.42566_f32, -12.28317_f32, -7.73064_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 67, "ct04.cbt", -2.30383_f32, -12.28317_f32, -7.73064_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 68, "ct04.cbt", -1.21535_f32, -12.28317_f32, -7.73064_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 69, "ct04.cbt", -0.18389_f32, -12.28317_f32, -7.73064_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 70, "ct04.cbt", -0.18389_f32, -12.28317_f32, -5.75142_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 71, "ct04.cbt", -1.31514_f32, -12.28317_f32, -5.75142_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 72, "ct04.cbt", -1.31514_f32, -12.28317_f32, -2.05952_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 73, "ct04.cbt", 0.10605_f32, -12.28317_f32, -2.05952_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 74, "ct04.cbt", 2.02872_f32, -12.28317_f32, -2.05952_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 75, "ct04.cbt", 3.84185_f32, -12.28317_f32, -2.05952_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 76, "ct04.cbt", 3.84185_f32, -12.28317_f32, 2.0788_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 77, "ct04.cbt", 3.84185_f32, -12.28317_f32, 4.74359_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 78, "ct04.cbt", 3.84185_f32, -12.28317_f32, 6.14552_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 79, "ct04.cbt", 1.21967_f32, -12.28317_f32, 6.14552_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 80, "ct04.cbt", 1.21967_f32, -12.28317_f32, 3.81069_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 81, "ct04.cbt", -0.32239_f32, -12.28317_f32, 3.81069_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 82, "ct04.cbt", -0.32239_f32, -12.28317_f32, 6.36227_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 83, "ct04.cbt", -1.01522_f32, -12.28317_f32, 6.36227_f32, 0.25_f32, 0.12_f32, 1)
    lg.add_item(SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + 84, "ct04.cbt", -1.01522_f32, -12.28317_f32, 6.36227_f32, 0.25_f32, 0.12_f32, 1)
    @logic = lg
    start_music!
    debug_puts "[ROOM] MOUNTED R08 dungeon2"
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
    debug_puts "[ROOM] UNLOADED R08 dungeon2"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
