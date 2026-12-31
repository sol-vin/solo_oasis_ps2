# Generator for All 32 `COV1` Room Overlays (`src/rooms/r00_starting_room.cr` .. `r31_credits.cr`)
# Emits idiomatic `class RoomScene < SoloOasis::RoomBase` + `Citrine.export_overlay(RoomScene, SoloOasis::GameState)`
# overlays referencing `SoloOasis::Palette`, `SoloOasis::Rooms`, `SoloOasis::*Items`, and dedicated
# per-room `src/logic/rXX_<slug>_logic.cr` modules (only for the 23 rooms with custom logic).

require "json"
require "../src/shared/room_registry"

module SoloOasisRoomCodegen
  struct SpritePropMeta
    include JSON::Serializable
    property tex_file : String
    property x : Float32
    property y : Float32
    property z : Float32
    property world_w : Float32
    property world_h : Float32
    property mode : Int32
    property yaw : Float32
    property bob_amp : Float32
    property bob_period : Float32
    property alpha : Int32
  end

  struct ZoneOverlayMeta
    include JSON::Serializable
    property user_id : Int32
    property bg_tex : String
    property bg2_tex : String
    property text : String
    property sfx_file : String
    property rev_sfx_file : String
    property fade_time : Float32
    property x1 : Int32 = 180
    property y1 : Int32 = 110
    property w1 : Int32 = 280
    property h1 : Int32 = 220
    property x2 : Int32 = 180
    property y2 : Int32 = 110
    property w2 : Int32 = 280
    property h2 : Int32 = 220
    property tx : Int32 = 120
    property ty : Int32 = 180
    property tw : Int32 = 400
    property th : Int32 = 100
    property font_size : Int32 = 16
    property text_align : Int32 = 1
    property text_black : Bool = false
  end

  struct ClickPropMeta
    include JSON::Serializable
    property user_id : Int32
    property tex_file : String
    property x : Float32
    property y : Float32
    property z : Float32
    property world_w : Float32
    property world_h : Float32
    property value : Int32
  end

  class RoomReportItem
    include JSON::Serializable
    property index : Int32
    property slug : String
    property dir_name : String
    property spawn_x : Float32
    property spawn_y : Float32
    property spawn_z : Float32
    property spawn_yaw : Float32
    property has_titlecard : Bool
    property has_font : Bool = false
    property font_nearest : Bool = false
    property music_cas : String
    property music_loop : Bool
    property footsteps : Array(String)
    property sprites : Array(SpritePropMeta)
    property zones : Array(ZoneOverlayMeta)
    property clicks : Array(ClickPropMeta)
    property extra_floats : Array(Float32)
  end

  REPO_ROOT   = File.expand_path("..", __DIR__)
  OUT_DIR     = File.join(REPO_ROOT, "src/rooms")
  REPORT_PATH = File.join(REPO_ROOT, "build/asset_report.json")

  MAX_SPRITES_PER_ROOM   = 16
  MAX_ZONES_PER_ROOM     =  8
  MAX_EYES_PER_ROOM      = 32
  EYE_FLOATS_STRIDE      =  6
  DIAL_KEY_RECT_BASE_IDX = 23
  DIAL_KEY_RECT_STRIDE   =  4
  MAX_APPLES_PER_ROOM    = 24
  APPLE_FLOATS_STRIDE    =  3
  MAX_PAWNS_PER_ROOM     = 16
  MAX_TREASURES_PER_ROOM = 96

  private def self.f32_lit(v : Float32) : String
    if v.nan? || v.infinite?
      "0.0_f32"
    elsif v.abs < 0.00001_f32
      "0.0_f32"
    else
      "#{v.round(5)}_f32"
    end
  end

  private def self.room_const_expr(slug : String, fallback_index : Int32) : String
    case slug
    when "starting_room"          then "SoloOasis::Rooms::STARTING_ROOM"
    when "unknown_caller"         then "SoloOasis::Rooms::UNKNOWN_CALLER"
    when "dungeon1"               then "SoloOasis::Rooms::DUNGEON_1"
    when "flyaway"                then "SoloOasis::Rooms::FLYAWAY"
    when "pineapple"              then "SoloOasis::Rooms::PINEAPPLE"
    when "sad_cactus"             then "SoloOasis::Rooms::SAD_CACTUS"
    when "topple"                 then "SoloOasis::Rooms::TOPPLE"
    when "space_room"             then "SoloOasis::Rooms::SPACE_ROOM"
    when "dungeon2"               then "SoloOasis::Rooms::DUNGEON_2"
    when "satan"                  then "SoloOasis::Rooms::SATAN"
    when "a_sunday_drive"         then "SoloOasis::Rooms::A_SUNDAY_DRIVE"
    when "always_listening"       then "SoloOasis::Rooms::ALWAYS_LISTENING"
    when "skull"                  then "SoloOasis::Rooms::SKULL"
    when "crystal"                then "SoloOasis::Rooms::CRYSTAL"
    when "ghost_room"             then "SoloOasis::Rooms::GHOST_ROOM"
    when "medieval"               then "SoloOasis::Rooms::MEDIEVAL"
    when "architect"              then "SoloOasis::Rooms::ARCHITECT"
    when "ready"                  then "SoloOasis::Rooms::READY"
    when "bathroom"               then "SoloOasis::Rooms::BATHROOM"
    when "helicopter"             then "SoloOasis::Rooms::HELICOPTER"
    when "marblewolf"             then "SoloOasis::Rooms::MARBLE_WOLF"
    when "flatgrass"              then "SoloOasis::Rooms::FLATGRASS"
    when "wraths_room"            then "SoloOasis::Rooms::WRATHS_ROOM"
    when "workplace-2025-gh"      then "SoloOasis::Rooms::WORKPLACE_2025_GH"
    when "error"                  then "SoloOasis::Rooms::ERROR"
    when "how_to_strip_your_baby" then "SoloOasis::Rooms::HOW_TO_STRIP_BABY"
    when "i_make_a_good_soup"     then "SoloOasis::Rooms::I_MAKE_A_GOOD_SOUP"
    when "12_hours_scene"         then "SoloOasis::Rooms::TWELVE_HOURS_SCENE"
    when "train"                  then "SoloOasis::Rooms::TRAIN"
    when "thebuns"                then "SoloOasis::Rooms::THE_BUNS"
    when "the_press_conference"   then "SoloOasis::Rooms::THE_PRESS_CONFERENCE"
    when "credits"                then "SoloOasis::Rooms::CREDITS"
    else                               fallback_index.to_s
    end
  end

  private def self.logic_module_for(slug : String) : Tuple(String, String)
    case slug
    when "starting_room"        then {"../logic/r00_starting_room_logic", "SoloOasis::StartingRoomLogic"}
    when "unknown_caller"       then {"../logic/r01_unknown_caller_logic", "SoloOasis::UnknownCallerLogic"}
    when "dungeon1"             then {"../logic/r02_dungeon1_logic", "SoloOasis::Dungeon1Logic"}
    when "flyaway"              then {"../logic/r03_flyaway_logic", "SoloOasis::FlyawayLogic"}
    when "pineapple"            then {"../logic/r04_pineapple_logic", "SoloOasis::PineappleLogic"}
    when "sad_cactus"           then {"../logic/r05_sad_cactus_logic", "SoloOasis::SadCactusLogic"}
    when "topple"               then {"../logic/r06_topple_logic", "SoloOasis::ToppleLogic"}
    when "space_room"           then {"../logic/r07_space_room_logic", "SoloOasis::SpaceRoomLogic"}
    when "dungeon2"             then {"../logic/r08_dungeon2_logic", "SoloOasis::Dungeon2Logic"}
    when "a_sunday_drive"       then {"../logic/r10_a_sunday_drive_logic", "SoloOasis::SundayDriveLogic"}
    when "always_listening"     then {"../logic/r11_always_listening_logic", "SoloOasis::AlwaysListeningLogic"}
    when "skull"                then {"../logic/r12_skull_logic", "SoloOasis::SkullLogic"}
    when "crystal"              then {"../logic/r13_crystal_logic", "SoloOasis::CrystalLogic"}
    when "ghost_room"           then {"../logic/r14_ghost_room_logic", "SoloOasis::GhostRoomLogic"}
    when "architect"            then {"../logic/r16_architect_logic", "SoloOasis::ArchitectLogic"}
    when "bathroom"             then {"../logic/r18_bathroom_logic", "SoloOasis::BathroomLogic"}
    when "helicopter"           then {"../logic/r19_helicopter_logic", "SoloOasis::HelicopterLogic"}
    when "marblewolf"           then {"../logic/r20_marblewolf_logic", "SoloOasis::MarbleWolfLogic"}
    when "workplace-2025-gh"    then {"../logic/r23_workplace_2025_gh_logic", "SoloOasis::WorkplaceLogic"}
    when "i_make_a_good_soup"   then {"../logic/r26_i_make_a_good_soup_logic", "SoloOasis::GoodSoupLogic"}
    when "thebuns"              then {"../logic/r29_thebuns_logic", "SoloOasis::TheBunsLogic"}
    when "the_press_conference" then {"../logic/r30_the_press_conference_logic", "SoloOasis::PressConferenceLogic"}
    when "credits"              then {"../logic/r31_credits_logic", "SoloOasis::CreditsLogic"}
    else                             {"", ""}
    end
  end

  private def self.zone_uid_expr(slug : String, uid : Int32) : String
    if slug == "starting_room"
      case uid
      when SoloOasis::StartingRoomItems::ZONE_BEEF_CARD     then "SoloOasis::StartingRoomItems::ZONE_BEEF_CARD"
      when SoloOasis::StartingRoomItems::ZONE_CHICKEN_CARD  then "SoloOasis::StartingRoomItems::ZONE_CHICKEN_CARD"
      when SoloOasis::StartingRoomItems::ZONE_VEGGIE_CARD   then "SoloOasis::StartingRoomItems::ZONE_VEGGIE_CARD"
      when SoloOasis::StartingRoomItems::ZONE_MUSHROOM_CARD then "SoloOasis::StartingRoomItems::ZONE_MUSHROOM_CARD"
      else                                                       "SoloOasis::WorldIds::ZONE_TRIGGER_BASE + #{uid - SoloOasis::WorldIds::ZONE_TRIGGER_BASE}"
      end
    elsif uid == SoloOasis::WorldIds::ZONE_TRIGGER_BASE
      "SoloOasis::WorldIds::ZONE_TRIGGER_BASE"
    else
      "SoloOasis::WorldIds::ZONE_TRIGGER_BASE + #{uid - SoloOasis::WorldIds::ZONE_TRIGGER_BASE}"
    end
  end

  private def self.sprite_mode_expr(mode : Int32) : String
    case mode
    when 0 then "SoloOasis::Config::BILLBOARD_MODE_FIXED_WALL"
    when 1 then "SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW"
    else        "SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED"
    end
  end

  private def self.text_align_expr(align : Int32) : String
    case align
    when 0 then "TextAlign::Left"
    when 2 then "TextAlign::Right"
    else        "TextAlign::Center"
    end
  end

  def self.run! : Nil
    Dir.mkdir_p(OUT_DIR)
    rooms = Array(RoomReportItem).from_json(File.read(REPORT_PATH))

    rooms.each do |r|
      out_file = File.join(OUT_DIR, "#{r.dir_name}.cr")
      req_logic, logic_type = logic_module_for(r.slug)
      room_id_expr = room_const_expr(r.slug, r.index)

      File.open(out_file, "w") do |f|
        f.puts "# AUTO-GENERATED COV1 ROOM OVERLAY: [R#{sprintf("%02d", r.index)}] #{r.slug}"
        f.puts "# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition."
        f.puts ""
        f.puts "require \"citrine\""
        f.puts "require \"citrine/overlay\""
        f.puts "require \"../shared/constants\""
        f.puts "require \"../shared/palette\""
        f.puts "require \"../shared/room_registry\""
        f.puts "require \"../shared/ipc\""
        f.puts "require \"../shared/room_base\""
        f.puts "require #{req_logic.inspect}" if !req_logic.empty?
        f.puts ""
        f.puts "class RoomScene < SoloOasis::RoomBase"
        if !logic_type.empty?
          f.puts "  @logic : #{logic_type}?"
          f.puts ""
        end
        f.puts "  def initialize(state : SoloOasis::GameState)"
        f.puts "    super("
        f.puts "      state,"
        f.puts "      #{room_id_expr},"
        f.puts "      #{r.dir_name.inspect},"
        f.puts "      Vector3.new(#{f32_lit(r.spawn_x)}, #{f32_lit(r.spawn_y)}, #{f32_lit(r.spawn_z)}),"
        f.puts "      #{f32_lit(r.spawn_yaw)},"
        f.puts "      SoloOasis::Rooms::NONE,"
        f.puts "      #{r.has_titlecard},"
        f.puts "      #{r.music_cas.inspect},"
        f.puts "      #{r.music_loop}"
        f.puts "    )"
        if !logic_type.empty?
          f.puts "    @logic = nil"
        end
        f.puts "  end"
        f.puts ""
        f.puts "  def enter"
        if r.has_font
          f.puts "    load_room_font!(#{r.font_nearest})"
        end
        if r.slug == "marblewolf"
          f.puts "    @rainbow_zones = true"
        end
        case r.slug
        when "sad_cactus"
          f.puts "    @clear_color = SoloOasis::Palette::SAD_CACTUS_MINT_SKY"
        when "dungeon2"
          f.puts "    @clear_color = SoloOasis::Palette::DUNGEON2_WARM_HAZE"
          f.puts "    enable_height_fog!(SoloOasis::Palette::DUNGEON2_WARM_HAZE, SoloOasis::Dungeon2Items::HEIGHT_FOG_Y_START, SoloOasis::Dungeon2Items::HEIGHT_FOG_Y_END)"
        when "flatgrass"
          f.puts "    @clear_color = SoloOasis::Palette::FLATGRASS_FOG_WHITE"
          f.puts "    enable_fog!(SoloOasis::Palette::FLATGRASS_FOG_WHITE, SoloOasis::FlatgrassItems::FOG_START_DIST, SoloOasis::FlatgrassItems::FOG_END_DIST)"
        when "always_listening"
          f.puts "    @clear_color = SoloOasis::Palette::DARK_ROOM_FOG_BLACK"
          f.puts "    enable_fog!(SoloOasis::Palette::DARK_ROOM_FOG_BLACK, SoloOasis::AlwaysListeningItems::FOG_START_DIST, SoloOasis::AlwaysListeningItems::FOG_END_DIST)"
        when "ghost_room"
          f.puts "    @clear_color = SoloOasis::Palette::DARK_ROOM_FOG_BLACK"
          f.puts "    enable_fog!(SoloOasis::Palette::DARK_ROOM_FOG_BLACK, SoloOasis::GhostRoomItems::FOG_START_DIST, SoloOasis::GhostRoomItems::FOG_END_DIST)"
          f.puts "    @unfogged_sprite_idx = SoloOasis::GhostRoomItems::SPRITE_MOON_UNFOGGED"
        when "helicopter"
          f.puts "    @footsteps_enabled = false"
        end

        r.footsteps.each do |fs|
          f.puts "    add_footstep(#{fs.inspect})"
        end

        r.sprites.first(MAX_SPRITES_PER_ROOM).each do |sp|
          alpha_expr = sp.alpha == 255 ? "SoloOasis::Config::MAX_ALPHA_U8_I32" : sp.alpha.to_s
          f.puts "    add_sprite(#{sp.tex_file.inspect}, #{f32_lit(sp.x)}, #{f32_lit(sp.y)}, #{f32_lit(sp.z)}, #{f32_lit(sp.world_w)}, #{f32_lit(sp.world_h)}, #{sprite_mode_expr(sp.mode)}, #{f32_lit(sp.yaw)}, #{f32_lit(sp.bob_amp)}, #{f32_lit(sp.bob_period)}, #{alpha_expr})"
        end

        r.zones.first(MAX_ZONES_PER_ROOM).each do |zn|
          uid_expr = zone_uid_expr(r.slug, zn.user_id)
          f.puts "    add_zone(#{uid_expr}, #{zn.bg_tex.inspect}, #{zn.bg2_tex.inspect}, #{zn.text.inspect}, #{zn.sfx_file.inspect}, #{zn.rev_sfx_file.inspect}, #{f32_lit(zn.fade_time)}, #{zn.x1}, #{zn.y1}, #{zn.w1}, #{zn.h1}, #{zn.x2}, #{zn.y2}, #{zn.w2}, #{zn.h2}, #{zn.tx}, #{zn.ty}, #{zn.tw}, #{zn.th}, #{zn.font_size}, #{text_align_expr(zn.text_align)}, #{zn.text_black})"
        end

        case r.slug
        when "starting_room"
          f.puts "    @logic = SoloOasis::StartingRoomLogic.new(self)"
        when "unknown_caller"
          f.puts "    lg = SoloOasis::UnknownCallerLogic.new(self)"
          SoloOasis::UnknownCallerItems::TOTAL_KEY_RECTS.times do |ki|
            kb = DIAL_KEY_RECT_BASE_IDX + ki * DIAL_KEY_RECT_STRIDE
            if kb + 3 < r.extra_floats.size
              f.puts "    lg.set_key_rect(#{ki}, #{f32_lit(r.extra_floats[kb])}, #{f32_lit(r.extra_floats[kb + 1])}, #{f32_lit(r.extra_floats[kb + 2])}, #{f32_lit(r.extra_floats[kb + 3])})"
            end
          end
          f.puts "    @logic = lg"
        when "dungeon1"
          f.puts "    lg = SoloOasis::Dungeon1Logic.new(self)"
          r.clicks.each do |cl|
            off = cl.user_id - SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST
            uid_expr = off == 0 ? "SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST" : "SoloOasis::Dungeon1Items::PROP_CURSED_WEAPON_FIRST + #{off}"
            f.puts "    lg.register_weapon(#{uid_expr})"
          end
          eye_cnt = r.extra_floats.size // EYE_FLOATS_STRIDE
          eye_cnt.clamp(0, MAX_EYES_PER_ROOM).times do |ei|
            eb = ei * EYE_FLOATS_STRIDE
            f.puts "    lg.add_eye(#{f32_lit(r.extra_floats[eb])}, #{f32_lit(r.extra_floats[eb + 1])}, #{f32_lit(r.extra_floats[eb + 2])}, #{f32_lit(r.extra_floats[eb + 3])}, #{f32_lit(r.extra_floats[eb + 4])}, #{f32_lit(r.extra_floats[eb + 5])})"
          end
          f.puts "    @logic = lg"
        when "flyaway"
          bw = r.extra_floats[0]? || 1.0_f32
          bh = r.extra_floats[1]? || 1.0_f32
          f.puts "    @logic = SoloOasis::FlyawayLogic.new(self, #{f32_lit(bw)}, #{f32_lit(bh)})"
        when "pineapple"
          f.puts "    lg = SoloOasis::PineappleLogic.new(self)"
          ap_cnt = r.extra_floats.size // APPLE_FLOATS_STRIDE
          ap_cnt.clamp(0, MAX_APPLES_PER_ROOM).times do |ai|
            ax = r.extra_floats[ai * APPLE_FLOATS_STRIDE]
            ay = r.extra_floats[ai * APPLE_FLOATS_STRIDE + 1]
            az = r.extra_floats[ai * APPLE_FLOATS_STRIDE + 2]
            uid_expr = ai == 0 ? "SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST" : "SoloOasis::PineappleItems::DYNAMIC_APPLE_FIRST + #{ai}"
            f.puts "    lg.spawn_apple(#{f32_lit(ax)}, #{f32_lit(ay)}, #{f32_lit(az)}, #{uid_expr})"
          end
          f.puts "    @logic = lg"
        when "sad_cactus"
          f.puts "    @logic = SoloOasis::SadCactusLogic.new(self, Vector3.new(#{f32_lit(r.spawn_x)}, #{f32_lit(r.spawn_y)}, #{f32_lit(r.spawn_z)}), #{f32_lit(r.spawn_yaw)})"
        when "topple"
          f.puts "    lg = SoloOasis::ToppleLogic.new(self)"
          r.clicks.first(MAX_PAWNS_PER_ROOM).each do |cl|
            off = cl.user_id - SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST
            uid_expr = off == 0 ? "SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST" : "SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + #{off}"
            f.puts "    lg.add_pawn(#{uid_expr}, #{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)})"
          end
          f.puts "    @logic = lg"
        when "space_room"
          f.puts "    @logic = SoloOasis::SpaceRoomLogic.new(self)"
        when "dungeon2"
          f.puts "    lg = SoloOasis::Dungeon2Logic.new(self)"
          r.clicks.first(MAX_TREASURES_PER_ROOM).each do |cl|
            off = cl.user_id - SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST
            uid_expr = off == 0 ? "SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST" : "SoloOasis::Dungeon2Items::PROP_TREASURE_FIRST + #{off}"
            f.puts "    lg.add_item(#{uid_expr}, #{cl.tex_file.inspect}, #{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)}, #{f32_lit(cl.world_w)}, #{f32_lit(cl.world_h)}, #{cl.value})"
          end
          f.puts "    @logic = lg"
        when "a_sunday_drive"
          f.puts "    @logic = SoloOasis::SundayDriveLogic.new(self)"
        when "always_listening"
          f.puts "    @logic = SoloOasis::AlwaysListeningLogic.new(self)"
        when "skull"
          vc = r.clicks.first?
          vx = vc ? vc.x : 19.20_f32
          vy = vc ? vc.y : -24.54_f32
          vz = vc ? vc.z : -17.28_f32
          f.puts "    @logic = SoloOasis::SkullLogic.new(self, Vector3.new(#{f32_lit(vx)}, #{f32_lit(vy)}, #{f32_lit(vz)}))"
        when "crystal"
          f.puts "    @logic = SoloOasis::CrystalLogic.new(self)"
        when "ghost_room"
          f.puts "    @logic = SoloOasis::GhostRoomLogic.new(self)"
        when "architect"
          vcnt = (r.extra_floats[0]? || SoloOasis::ArchitectItems::DEFAULT_VO_COUNT.to_f32).to_i32
          f.puts "    @logic = SoloOasis::ArchitectLogic.new(self, #{vcnt})"
        when "bathroom"
          vcnt = (r.extra_floats[0]? || SoloOasis::BathroomItems::DEFAULT_VO_COUNT.to_f32).to_i32
          f.puts "    @logic = SoloOasis::BathroomLogic.new(self, #{vcnt})"
        when "helicopter"
          f.puts "    @logic = SoloOasis::HelicopterLogic.new(self)"
        when "marblewolf"
          f.puts "    @logic = SoloOasis::MarbleWolfLogic.new(self)"
        when "workplace-2025-gh"
          f.puts "    @logic = SoloOasis::WorkplaceLogic.new(self)"
        when "i_make_a_good_soup"
          f.puts "    @logic = SoloOasis::GoodSoupLogic.new(self)"
        when "thebuns"
          mw = r.extra_floats[0]? || 2.04_f32
          mh = r.extra_floats[1]? || 2.21_f32
          f.puts "    @logic = SoloOasis::TheBunsLogic.new(self, #{f32_lit(mw)}, #{f32_lit(mh)})"
        when "the_press_conference"
          tw = r.extra_floats[0]? || 2.49_f32
          th = r.extra_floats[1]? || 3.87_f32
          f.puts "    @logic = SoloOasis::PressConferenceLogic.new(self, #{f32_lit(tw)}, #{f32_lit(th)})"
        when "credits"
          f.puts "    @logic = SoloOasis::CreditsLogic.new(self)"
        end

        f.puts "    start_music!"
        f.puts "    debug_puts \"[ROOM] MOUNTED R#{sprintf("%02d", r.index)} #{r.slug}\""
        f.puts "  end"

        if !logic_type.empty?
          f.puts ""
          f.puts "  def update_room(dt : Float32) : Nil"
          f.puts "    if lg = @logic"
          f.puts "      lg.step(dt)"
          f.puts "    end"
          f.puts "    nil"
          f.puts "  end"

          has_3d_extra = [
            "dungeon1", "flyaway", "pineapple", "sad_cactus", "topple",
            "space_room", "dungeon2", "always_listening", "skull",
            "helicopter", "marblewolf", "thebuns", "the_press_conference", "credits",
          ].includes?(r.slug)

          if has_3d_extra
            f.puts ""
            f.puts "  def draw_3d_extra : Nil"
            f.puts "    if lg = @logic"
            f.puts "      lg.draw_3d_extra"
            f.puts "    end"
            f.puts "    nil"
            f.puts "  end"
          end

          has_2d_before_hud = [
            "starting_room", "dungeon1", "flyaway", "pineapple", "sad_cactus",
            "topple", "dungeon2", "a_sunday_drive", "skull", "crystal",
            "architect", "bathroom", "helicopter", "marblewolf", "workplace-2025-gh", "credits",
          ].includes?(r.slug)

          if has_2d_before_hud
            f.puts ""
            f.puts "  def draw_2d_before_hud : Nil"
            f.puts "    if lg = @logic"
            f.puts "      lg.draw_2d_extra"
            f.puts "    end"
            f.puts "    nil"
            f.puts "  end"
          end

          if r.slug == "unknown_caller"
            f.puts ""
            f.puts "  def draw_2d_after_hud : Nil"
            f.puts "    if lg = @logic"
            f.puts "      lg.draw_2d"
            f.puts "    end"
            f.puts "    nil"
            f.puts "  end"
          end

          f.puts ""
          f.puts "  def on_exit : Nil"
          f.puts "    if lg = @logic"
          f.puts "      lg.on_exit"
          f.puts "    end"
          f.puts "    @logic = nil"
          f.puts "    debug_puts \"[ROOM] UNLOADED R#{sprintf("%02d", r.index)} #{r.slug}\""
          f.puts "    nil"
          f.puts "  end"
        else
          f.puts ""
          f.puts "  def on_exit : Nil"
          f.puts "    debug_puts \"[ROOM] UNLOADED R#{sprintf("%02d", r.index)} #{r.slug}\""
          f.puts "    nil"
          f.puts "  end"
        end

        f.puts "end"
        f.puts ""
        f.puts "Citrine.export_overlay(RoomScene, SoloOasis::GameState)"
      end
    end

    puts "=== GENERATED ALL #{rooms.size} ZERO-POINTER COV1 ROOM OVERLAYS IN #{OUT_DIR} ==="
  end
end

SoloOasisRoomCodegen.run!
