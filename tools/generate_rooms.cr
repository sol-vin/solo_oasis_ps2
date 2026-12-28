# Generator for All 32 `COV1` Room Overlays (`src/rooms/r00_starting_room.cr` .. `r31_credits.cr`)
# Emits idiomatic `class RoomScene < SoloOasis::RoomBase` + `Citrine.export_overlay(RoomScene, SoloOasis::GameState)`
# overlays with zero raw pointers, zero manual `__ovl_*` hooks, and automatic SPU2 `.vag` duration inspection.

require "json"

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

  OUT_DIR     = "Z:/solo_oasis_ps2/src/rooms"
  REPORT_PATH = "Z:/solo_oasis_ps2/build/asset_report.json"

  private def self.f32_lit(v : Float32) : String
    if v.nan? || v.infinite?
      "0.0_f32"
    elsif v.abs < 0.00001_f32
      "0.0_f32"
    else
      "#{v.round(5)}_f32"
    end
  end

  def self.run! : Nil
    Dir.mkdir_p(OUT_DIR)
    rooms = Array(RoomReportItem).from_json(File.read(REPORT_PATH))

    rooms.each do |r|
      out_file = File.join(OUT_DIR, "#{r.dir_name}.cr")
      req_gameplay = case r.index
                     when 0..8               then "../gameplay/hub_and_beef"
                     when 10..14, 16, 18..20 then "../gameplay/chicken_track"
                     when 23, 26, 29, 30, 31 then "../gameplay/veggie_and_finale"
                     else                         ""
                     end

      logic_type = case r.slug
                   when "starting_room"         then "SoloOasis::StartingRoomLogic"
                   when "unknown_caller"        then "SoloOasis::UnknownCallerLogic"
                   when "dungeon1"              then "SoloOasis::Dungeon1Logic"
                   when "flyaway"               then "SoloOasis::FlyawayLogic"
                   when "pineapple"             then "SoloOasis::PineappleLogic"
                   when "sad_cactus"            then "SoloOasis::SadCactusLogic"
                   when "topple"                then "SoloOasis::ToppleLogic"
                   when "space_room"            then "SoloOasis::SpaceRoomLogic"
                   when "dungeon2"              then "SoloOasis::Dungeon2Logic"
                   when "a_sunday_drive"        then "SoloOasis::SundayDriveLogic"
                   when "always_listening"      then "SoloOasis::AlwaysListeningLogic"
                   when "skull"                 then "SoloOasis::SkullLogic"
                   when "crystal"               then "SoloOasis::CrystalLogic"
                   when "ghost_room"            then "SoloOasis::GhostRoomLogic"
                   when "architect", "bathroom" then "SoloOasis::HandVoiceRoomLogic"
                   when "helicopter"            then "SoloOasis::HelicopterLogic"
                   when "marblewolf"            then "SoloOasis::MarbleWolfLogic"
                   when "workplace-2025-gh"     then "SoloOasis::WorkplaceLogic"
                   when "i_make_a_good_soup"    then "SoloOasis::GoodSoupLogic"
                   when "thebuns"               then "SoloOasis::TheBunsLogic"
                   when "the_press_conference"  then "SoloOasis::PressConferenceLogic"
                   when "credits"               then "SoloOasis::CreditsLogic"
                   else                              ""
                   end

      File.open(out_file, "w") do |f|
        f.puts "# AUTO-GENERATED COV1 ROOM OVERLAY: [R#{sprintf("%02d", r.index)}] #{r.slug}"
        f.puts "# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition."
        f.puts ""
        f.puts "require \"citrine\""
        f.puts "require \"citrine/overlay\""
        f.puts "require \"../shared/ipc\""
        f.puts "require \"../shared/room_base\""
        f.puts "require #{req_gameplay.inspect}" if !req_gameplay.empty?
        f.puts ""
        f.puts "class RoomScene < SoloOasis::RoomBase"
        if !logic_type.empty?
          f.puts "  @logic : #{logic_type}?"
          f.puts ""
        end
        f.puts "  def initialize(state : SoloOasis::GameState)"
        f.puts "    super("
        f.puts "      state,"
        f.puts "      #{r.index},"
        f.puts "      #{r.dir_name.inspect},"
        f.puts "      Vector3.new(#{f32_lit(r.spawn_x)}, #{f32_lit(r.spawn_y)}, #{f32_lit(r.spawn_z)}),"
        f.puts "      #{f32_lit(r.spawn_yaw)},"
        f.puts "      -1,"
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
          f.puts "    @clear_color = Color.new(127_u8, 240_u8, 217_u8, 255_u8)"
        when "dungeon2"
          f.puts "    @clear_color = Color.new(255_u8, 249_u8, 228_u8, 255_u8)"
          f.puts "    enable_height_fog!(Color.new(255_u8, 249_u8, 228_u8, 255_u8), 1.0_f32, 11.5_f32)"
        when "flatgrass"
          f.puts "    @clear_color = Color::White"
          f.puts "    enable_fog!(Color::White, 3.0_f32, 38.0_f32)"
        when "always_listening"
          f.puts "    @clear_color = Color::Black"
          f.puts "    enable_fog!(Color::Black, 2.0_f32, 16.0_f32)"
        when "ghost_room"
          f.puts "    @clear_color = Color::Black"
          f.puts "    enable_fog!(Color::Black, 1.5_f32, 14.0_f32)"
          f.puts "    @unfogged_sprite_idx = 1"
        end

        r.footsteps.each do |fs|
          f.puts "    add_footstep(#{fs.inspect})"
        end

        r.sprites.first(16).each do |sp|
          f.puts "    add_sprite(#{sp.tex_file.inspect}, #{f32_lit(sp.x)}, #{f32_lit(sp.y)}, #{f32_lit(sp.z)}, #{f32_lit(sp.world_w)}, #{f32_lit(sp.world_h)}, #{sp.mode}, #{f32_lit(sp.yaw)}, #{f32_lit(sp.bob_amp)}, #{f32_lit(sp.bob_period)}, #{sp.alpha})"
        end

        r.zones.first(8).each do |zn|
          f.puts "    add_zone(#{zn.user_id}, #{zn.bg_tex.inspect}, #{zn.bg2_tex.inspect}, #{zn.text.inspect}, #{zn.sfx_file.inspect}, #{zn.rev_sfx_file.inspect}, #{f32_lit(zn.fade_time)}, #{zn.x1}, #{zn.y1}, #{zn.w1}, #{zn.h1}, #{zn.x2}, #{zn.y2}, #{zn.w2}, #{zn.h2}, #{zn.tx}, #{zn.ty}, #{zn.tw}, #{zn.th}, #{zn.font_size}, #{zn.text_align}, #{zn.text_black})"
        end

        case r.slug
        when "starting_room"
          f.puts "    @logic = SoloOasis::StartingRoomLogic.new(self)"
        when "unknown_caller"
          f.puts "    lg = SoloOasis::UnknownCallerLogic.new(self)"
          13.times do |ki|
            kb = 23 + ki * 4
            if kb + 3 < r.extra_floats.size
              f.puts "    lg.set_key_rect(#{ki}, #{f32_lit(r.extra_floats[kb])}, #{f32_lit(r.extra_floats[kb + 1])}, #{f32_lit(r.extra_floats[kb + 2])}, #{f32_lit(r.extra_floats[kb + 3])})"
            end
          end
          f.puts "    @logic = lg"
        when "dungeon1"
          f.puts "    lg = SoloOasis::Dungeon1Logic.new(self)"
          eye_cnt = r.extra_floats.size // 6
          eye_cnt.clamp(0, 32).times do |ei|
            eb = ei * 6
            f.puts "    lg.add_eye(#{f32_lit(r.extra_floats[eb])}, #{f32_lit(r.extra_floats[eb + 1])}, #{f32_lit(r.extra_floats[eb + 2])}, #{f32_lit(r.extra_floats[eb + 3])}, #{f32_lit(r.extra_floats[eb + 4])}, #{f32_lit(r.extra_floats[eb + 5])})"
          end
          f.puts "    @logic = lg"
        when "flyaway"
          bw = r.extra_floats[0]? || 1.0_f32
          bh = r.extra_floats[1]? || 1.0_f32
          f.puts "    @logic = SoloOasis::FlyawayLogic.new(self, #{f32_lit(bw)}, #{f32_lit(bh)})"
        when "pineapple"
          f.puts "    lg = SoloOasis::PineappleLogic.new(self)"
          ap_cnt = r.extra_floats.size // 3
          ap_cnt.clamp(0, 24).times do |ai|
            ax = r.extra_floats[ai * 3]
            ay = r.extra_floats[ai * 3 + 1]
            az = r.extra_floats[ai * 3 + 2]
            f.puts "    lg.spawn_apple(#{f32_lit(ax)}, #{f32_lit(ay)}, #{f32_lit(az)}, #{100 + ai})"
          end
          f.puts "    @logic = lg"
        when "sad_cactus"
          f.puts "    @logic = SoloOasis::SadCactusLogic.new(self, Vector3.new(#{f32_lit(r.spawn_x)}, #{f32_lit(r.spawn_y)}, #{f32_lit(r.spawn_z)}), #{f32_lit(r.spawn_yaw)})"
        when "topple"
          f.puts "    lg = SoloOasis::ToppleLogic.new(self)"
          r.clicks.first(16).each do |cl|
            f.puts "    lg.add_pawn(#{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)})"
          end
          f.puts "    @logic = lg"
        when "space_room"
          f.puts "    @logic = SoloOasis::SpaceRoomLogic.new(self)"
        when "dungeon2"
          f.puts "    lg = SoloOasis::Dungeon2Logic.new(self)"
          r.clicks.first(96).each do |cl|
            f.puts "    lg.add_item(#{cl.user_id}, #{cl.tex_file.inspect}, #{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)}, #{f32_lit(cl.world_w)}, #{f32_lit(cl.world_h)}, #{cl.value})"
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
        when "architect", "bathroom"
          vcnt = (r.extra_floats[0]? || 8.0_f32).to_i32
          rep_d = (r.slug == "architect") ? 3.0_f32 : 5.0_f32
          f.puts "    @logic = SoloOasis::HandVoiceRoomLogic.new(self, #{vcnt}, #{f32_lit(rep_d)})"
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
