# Generator for All 32 `COV1` Room Overlays (`src/rooms/r00_starting_room.cr` .. `r31_credits.cr`)
# Reads `build/asset_report.json` so every room's spawn, sprites, zones, footsteps, and click
# targets match `Z:\soupjam-2026` with zero manual coordinate transcription errors.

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

      File.open(out_file, "w") do |f|
        f.puts "# AUTO-GENERATED COV1 ROOM OVERLAY: [R#{sprintf("%02d", r.index)}] #{r.slug}"
        f.puts "# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition."
        f.puts ""
        f.puts "require \"citrine\""
        f.puts "require \"../shared/ipc\""
        f.puts "require \"../shared/room_base\""
        f.puts "require #{req_gameplay.inspect}" if !req_gameplay.empty?
        f.puts ""
        f.puts "module RoomOverlayHost"
        f.puts "  @@base : SoloOasis::RoomBase? = nil"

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

        if !logic_type.empty?
          f.puts "  @@logic : #{logic_type}? = nil"
        end
        f.puts ""
        f.puts "  def self.init(ipc_addr : UInt32) : Int32"
        f.puts "    spawn = Vector3.new(#{f32_lit(r.spawn_x)}, #{f32_lit(r.spawn_y)}, #{f32_lit(r.spawn_z)})"
        f.puts "    b = SoloOasis::RoomBase.new("
        f.puts "      #{r.index},"
        f.puts "      #{r.dir_name.inspect},"
        f.puts "      ipc_addr,"
        f.puts "      spawn,"
        f.puts "      #{f32_lit(r.spawn_yaw)},"
        f.puts "      -1,"
        f.puts "      #{r.has_titlecard},"
        f.puts "      #{r.music_cas.inspect},"
        f.puts "      #{r.music_loop}"
        f.puts "    )"
        if r.has_font
          f.puts "    b.load_room_font!(#{r.font_nearest})"
        end
        case r.slug
        when "sad_cactus"
          f.puts "    b.clear_color = Color.new(127_u8, 240_u8, 217_u8, 255_u8)"
        when "flatgrass"
          f.puts "    b.clear_color = Color::White"
          f.puts "    b.enable_fog!(Color::White, 3.0_f32, 38.0_f32)"
        when "always_listening"
          f.puts "    b.clear_color = Color::Black"
          f.puts "    b.enable_fog!(Color::Black, 2.0_f32, 16.0_f32)"
        when "ghost_room"
          f.puts "    b.clear_color = Color::Black"
          f.puts "    b.enable_fog!(Color::Black, 1.5_f32, 14.0_f32)"
          f.puts "    b.unfogged_sprite_idx = 1"
        end

        r.footsteps.each do |fs|
          f.puts "    b.add_footstep(#{fs.inspect})"
        end

        r.sprites.first(16).each do |sp|
          f.puts "    b.add_sprite(#{sp.tex_file.inspect}, #{f32_lit(sp.x)}, #{f32_lit(sp.y)}, #{f32_lit(sp.z)}, #{f32_lit(sp.world_w)}, #{f32_lit(sp.world_h)}, #{sp.mode}, #{f32_lit(sp.yaw)}, #{f32_lit(sp.bob_amp)}, #{f32_lit(sp.bob_period)}, #{sp.alpha})"
        end

        r.zones.first(8).each do |zn|
          f.puts "    b.add_zone(#{zn.user_id}, #{zn.bg_tex.inspect}, #{zn.bg2_tex.inspect}, #{zn.text.inspect}, #{zn.sfx_file.inspect}, #{zn.rev_sfx_file.inspect}, #{f32_lit(zn.fade_time)}, #{zn.x1}, #{zn.y1}, #{zn.w1}, #{zn.h1}, #{zn.x2}, #{zn.y2}, #{zn.w2}, #{zn.h2}, #{zn.tx}, #{zn.ty}, #{zn.tw}, #{zn.th}, #{zn.font_size}, #{zn.text_align}, #{zn.text_black})"
        end

        # Instantiate custom room logic & wire room-specific coordinates
        case r.slug
        when "starting_room"
          f.puts "    lg = SoloOasis::StartingRoomLogic.new(b)"
          f.puts "    @@logic = lg"
        when "unknown_caller"
          f.puts "    lg = SoloOasis::UnknownCallerLogic.new(b)"
          r.extra_floats.first(23).each_with_index do |dur, di|
            f.puts "    lg.set_call_duration(#{di}, #{f32_lit(dur)})"
          end
          13.times do |ki|
            kb = 23 + ki * 4
            if kb + 3 < r.extra_floats.size
              f.puts "    lg.set_key_rect(#{ki}, #{f32_lit(r.extra_floats[kb])}, #{f32_lit(r.extra_floats[kb + 1])}, #{f32_lit(r.extra_floats[kb + 2])}, #{f32_lit(r.extra_floats[kb + 3])})"
            end
          end
          f.puts "    @@logic = lg"
        when "dungeon1"
          f.puts "    lg = SoloOasis::Dungeon1Logic.new(b)"
          eye_cnt = r.extra_floats.size // 6
          eye_cnt.clamp(0, 32).times do |ei|
            eb = ei * 6
            f.puts "    lg.add_eye(#{f32_lit(r.extra_floats[eb])}, #{f32_lit(r.extra_floats[eb + 1])}, #{f32_lit(r.extra_floats[eb + 2])}, #{f32_lit(r.extra_floats[eb + 3])}, #{f32_lit(r.extra_floats[eb + 4])}, #{f32_lit(r.extra_floats[eb + 5])})"
          end
          f.puts "    @@logic = lg"
        when "flyaway"
          bw = r.extra_floats[0]? || 1.0_f32
          bh = r.extra_floats[1]? || 1.0_f32
          f.puts "    lg = SoloOasis::FlyawayLogic.new(b, #{f32_lit(bw)}, #{f32_lit(bh)})"
          f.puts "    @@logic = lg"
        when "pineapple"
          f.puts "    lg = SoloOasis::PineappleLogic.new(b)"
          ap_cnt = r.extra_floats.size // 3
          ap_cnt.clamp(0, 24).times do |ai|
            ax = r.extra_floats[ai * 3]
            ay = r.extra_floats[ai * 3 + 1]
            az = r.extra_floats[ai * 3 + 2]
            f.puts "    lg.spawn_apple(#{f32_lit(ax)}, #{f32_lit(ay)}, #{f32_lit(az)}, #{100 + ai})"
          end
          f.puts "    @@logic = lg"
        when "sad_cactus"
          f.puts "    lg = SoloOasis::SadCactusLogic.new(b, spawn, #{f32_lit(r.spawn_yaw)})"
          f.puts "    @@logic = lg"
        when "topple"
          f.puts "    lg = SoloOasis::ToppleLogic.new(b)"
          r.clicks.first(16).each do |cl|
            f.puts "    lg.add_pawn(#{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)})"
          end
          f.puts "    @@logic = lg"
        when "space_room"
          f.puts "    lg = SoloOasis::SpaceRoomLogic.new(b)"
          f.puts "    @@logic = lg"
        when "dungeon2"
          f.puts "    lg = SoloOasis::Dungeon2Logic.new(b)"
          r.clicks.first(96).each do |cl|
            f.puts "    lg.add_item(#{cl.user_id}, #{cl.tex_file.inspect}, #{f32_lit(cl.x)}, #{f32_lit(cl.y)}, #{f32_lit(cl.z)}, #{f32_lit(cl.world_w)}, #{f32_lit(cl.world_h)}, #{cl.value})"
          end
          f.puts "    @@logic = lg"
        when "a_sunday_drive"
          f.puts "    lg = SoloOasis::SundayDriveLogic.new(b)"
          f.puts "    @@logic = lg"
        when "always_listening"
          f.puts "    lg = SoloOasis::AlwaysListeningLogic.new(b)"
          f.puts "    @@logic = lg"
        when "skull"
          vc = r.clicks.first?
          vx = vc ? vc.x : 19.20_f32
          vy = vc ? vc.y : -24.54_f32
          vz = vc ? vc.z : -17.28_f32
          f.puts "    lg = SoloOasis::SkullLogic.new(b, Vector3.new(#{f32_lit(vx)}, #{f32_lit(vy)}, #{f32_lit(vz)}))"
          f.puts "    @@logic = lg"
        when "crystal"
          f.puts "    lg = SoloOasis::CrystalLogic.new(b)"
          f.puts "    @@logic = lg"
        when "ghost_room"
          f.puts "    lg = SoloOasis::GhostRoomLogic.new(b)"
          f.puts "    @@logic = lg"
        when "architect", "bathroom"
          vcnt = (r.extra_floats[0]? || 8.0_f32).to_i32
          rep_d = (r.slug == "architect") ? 3.0_f32 : 5.0_f32
          f.puts "    lg = SoloOasis::HandVoiceRoomLogic.new(b, #{vcnt}, #{f32_lit(rep_d)})"
          vcnt.times do |vi|
            dur = r.extra_floats[vi + 1]? || 3.5_f32
            f.puts "    lg.set_vo_duration(#{vi}, #{f32_lit(dur)})"
          end
          f.puts "    @@logic = lg"
        when "helicopter"
          f.puts "    lg = SoloOasis::HelicopterLogic.new(b)"
          f.puts "    @@logic = lg"
        when "marblewolf"
          f.puts "    lg = SoloOasis::MarbleWolfLogic.new(b)"
          f.puts "    @@logic = lg"
        when "workplace-2025-gh"
          f.puts "    lg = SoloOasis::WorkplaceLogic.new(b)"
          f.puts "    @@logic = lg"
        when "i_make_a_good_soup"
          pdur = r.extra_floats[0]? || 1.86_f32
          f.puts "    lg = SoloOasis::GoodSoupLogic.new(b, #{f32_lit(pdur)})"
          f.puts "    @@logic = lg"
        when "thebuns"
          mw = r.extra_floats[0]? || 2.04_f32
          mh = r.extra_floats[1]? || 2.21_f32
          f.puts "    lg = SoloOasis::TheBunsLogic.new(b, #{f32_lit(mw)}, #{f32_lit(mh)})"
          f.puts "    @@logic = lg"
        when "the_press_conference"
          tw = r.extra_floats[0]? || 2.49_f32
          th = r.extra_floats[1]? || 3.87_f32
          f.puts "    lg = SoloOasis::PressConferenceLogic.new(b, #{f32_lit(tw)}, #{f32_lit(th)})"
          f.puts "    @@logic = lg"
        when "credits"
          f.puts "    lg = SoloOasis::CreditsLogic.new(b)"
          f.puts "    @@logic = lg"
        end

        f.puts "    b.start_music!"
        f.puts "    @@base = b"
        f.puts "    debug_puts \"[ROOM] MOUNTED R#{sprintf("%02d", r.index)} #{r.slug}\""
        f.puts "    1"
        f.puts "  end"
        f.puts ""
        f.puts "  def self.step : Int32"
        f.puts "    if b = @@base"
        f.puts "      dt = b.step_common"
        if !logic_type.empty?
          f.puts "      if lg = @@logic"
          f.puts "        lg.step(dt)"
          f.puts "      end"
        end
        f.puts "    end"
        f.puts "    1"
        f.puts "  end"
        f.puts ""
        f.puts "  def self.draw : Int32"
        f.puts "    if b = @@base"
        f.puts "      Citrine.clear_background(b.clear_color)"
        f.puts "      Citrine.begin_mode_3d(b.fps.camera)"
        f.puts "      b.draw_3d_world_and_sprites"

        has_3d_extra = [
          "dungeon1", "flyaway", "pineapple", "sad_cactus", "topple",
          "space_room", "dungeon2", "always_listening", "skull",
          "helicopter", "marblewolf", "thebuns", "the_press_conference", "credits",
        ].includes?(r.slug)

        if has_3d_extra
          f.puts "      if lg = @@logic"
          f.puts "        lg.draw_3d_extra"
          f.puts "      end"
        end
        f.puts "      Citrine.end_mode_3d"

        has_2d_before_hud = [
          "starting_room", "dungeon1", "flyaway", "pineapple", "sad_cactus",
          "topple", "dungeon2", "a_sunday_drive", "skull", "crystal",
          "architect", "bathroom", "helicopter", "marblewolf", "workplace-2025-gh", "credits",
        ].includes?(r.slug)

        if has_2d_before_hud
          f.puts "      if lg = @@logic"
          f.puts "        lg.draw_2d_extra"
          f.puts "      end"
        end

        rainbow_z = (r.slug == "marblewolf")
        f.puts "      b.draw_2d_overlays_and_hud(#{rainbow_z})"

        if r.slug == "unknown_caller"
          f.puts "      if lg = @@logic"
          f.puts "        lg.draw_2d"
          f.puts "      end"
        end

        f.puts "    end"
        f.puts "    1"
        f.puts "  end"
        f.puts ""
        f.puts "  def self.shutdown : Int32"
        if !logic_type.empty?
          f.puts "    if lg = @@logic"
          f.puts "      lg.free!"
          f.puts "    end"
          f.puts "    @@logic = nil"
        end
        f.puts "    if b = @@base"
        f.puts "      b.shutdown!"
        f.puts "    end"
        f.puts "    @@base = nil"
        f.puts "    debug_puts \"[ROOM] UNLOADED R#{sprintf("%02d", r.index)} #{r.slug}\""
        f.puts "    1"
        f.puts "  end"
        f.puts "end"
        f.puts ""
        f.puts "def __ovl_init(ipc_addr : UInt32) : Int32"
        f.puts "  RoomOverlayHost.init(ipc_addr)"
        f.puts "end"
        f.puts ""
        f.puts "def __ovl_step : Int32"
        f.puts "  RoomOverlayHost.step"
        f.puts "end"
        f.puts ""
        f.puts "def __ovl_draw : Int32"
        f.puts "  RoomOverlayHost.draw"
        f.puts "end"
        f.puts ""
        f.puts "def __ovl_shutdown : Int32"
        f.puts "  RoomOverlayHost.shutdown"
        f.puts "end"
      end
    end

    puts "=== GENERATED ALL #{rooms.size} COV1 ROOM OVERLAYS IN #{OUT_DIR} ==="
  end
end

SoloOasisRoomCodegen.run!
