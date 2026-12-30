require "libffmpeg"
require "citrine/importers/fluorite_media"
require "citrine/importers/font_importer"
require "citrine/tools/model_importer"
require "./timeline_baker"
require "json"

module SoloOasisAssetTools
  SOUPJAM_ROOT = (ENV["SOUPJAM_ROOT"]? || "Z:/soupjam-2026").gsub('\\', '/')
  OUT_ROOT     = (ENV["SOLO_OASIS_ROOT"]? || File.expand_path("..", __DIR__)).gsub('\\', '/')

  alias Tscn = Citrine::Importers::TscnImporter
  alias TexCond = Citrine::Importers::TextureConditioner
  alias FontImp = Citrine::Importers::FontImporter
  alias MeshImp = Citrine::Importers::MeshImporter
  alias ModelImp = Citrine::Tools::ModelImporter
  alias FbxImp = Citrine::Importers::FbxImporter
  alias ColBake = Citrine::Importers::CollisionBaker
  alias TimeBake = SoloOasisAssetTools::TimelineBaker
  alias Dsp = Citrine::Importers::AudioDsp

  ROOM_SLUGS = [
    "starting_room",
    # Beef track (R01..R09)
    "unknown_caller",
    "dungeon1",
    "flyaway",
    "pineapple",
    "sad_cactus",
    "topple",
    "space_room",
    "dungeon2",
    "satan",
    # Chicken track (R10..R22)
    "a_sunday_drive",
    "always_listening",
    "skull",
    "crystal",
    "ghost_room",
    "medieval",
    "architect",
    "ready",
    "bathroom",
    "helicopter",
    "marblewolf",
    "flatgrass",
    "wraths_room",
    # Veggie track (R23..R29)
    "workplace-2025-gh",
    "error",
    "how_to_strip_your_baby",
    "i_make_a_good_soup",
    "this_scene_took_12_hours_to_make",
    "train",
    "thebuns",
    # Mushroom finale (R30..R31)
    "the_press_conference",
    "credits",
  ]

  def self.room_dir_name(idx : Int32, slug : String) : String
    clean = slug.gsub("-", "_")
    sprintf("r%02d_%s", idx, clean)
  end

  def self.room_index_for_slug(slug : String) : Int32
    ROOM_SLUGS.index(slug) || 0
  end

  def self.track_for_room(idx : Int32) : Int32
    case idx
    when 0      then 0 # Hub
    when 1..9   then 1 # Beef
    when 10..22 then 2 # Chicken
    when 23..29 then 3 # Veggie
    else             4 # Mushroom Finale
    end
  end

  def self.unquote(s : String?) : String
    return "" unless s
    t = s.strip
    if t.starts_with?('"') && t.ends_with?('"') && t.size >= 2
      t[1...-1].gsub("\\n", "\n").gsub("\\\"", "\"").gsub("\\\\", "\\")
    else
      t
    end
  end

  def self.parse_string_array(raw : String?) : Array(String)
    return [] of String unless raw
    out = [] of String
    raw.scan(/"((?:[^"\\]|\\.)*)"/) do |md|
      out << md[1].gsub("\\\"", "\"").gsub("\\n", "\n")
    end
    out
  end

  def self.res_to_abs(res_path : String) : String
    rel = res_path.sub(/^res:\/\//, "")
    cand = File.join(SOUPJAM_ROOT, rel)
    return cand if File.exists?(cand)

    # Fallback for `.godot/imported/<basename>-<md5>.ctex` references
    if rel.starts_with?(".godot/imported/")
      base = File.basename(rel)
      if md = base.match(/^(.+\.(?:png|jpg|jpeg|bmp))-[0-9a-f]+/i)
        orig_name = md[1]
        Dir.glob("#{SOUPJAM_ROOT}/rooms/**/#{orig_name}").first?.try { |p| return p }
        Dir.glob("#{SOUPJAM_ROOT}/images/**/#{orig_name}").first?.try { |p| return p }
      end
    end
    cand
  end

  def self.extract_ref(expr : String?) : Tuple(String, String)?
    return nil unless expr
    if md = expr.match(/(ExtResource|SubResource)\("([^"]+)"\)/)
      {md[1], md[2]}
    else
      nil
    end
  end

  # Parses Godot `Gradient` subresource into sorted stops `[{offset, StaticArray[r,g,b,a]}]`.
  def self.parse_gradient_stops(grad_sub : Tscn::SubResource?) : Array(Tuple(Float32, StaticArray(UInt8, 4)))
    default_stops = [
      {0.0_f32, StaticArray[0_u8, 0_u8, 0_u8, 255_u8]},
      {1.0_f32, StaticArray[255_u8, 255_u8, 255_u8, 255_u8]},
    ]
    return default_stops unless grad_sub

    colors_raw = grad_sub.props["colors"]?
    return default_stops unless colors_raw
    cvals = Tscn.parse_floats_inside(colors_raw)
    count = cvals.size // 4
    return default_stops if count <= 0

    offsets = if off_raw = grad_sub.props["offsets"]?
                Tscn.parse_floats_inside(off_raw)
              else
                Array(Float32).new(count) { |i| count > 1 ? (i.to_f32 / (count - 1).to_f32) : 0.0_f32 }
              end

    out = Array(Tuple(Float32, StaticArray(UInt8, 4))).new(count)
    count.times do |i|
      t = offsets[i]? || (count > 1 ? i.to_f32 / (count - 1).to_f32 : 0.0_f32)
      r = (cvals[i * 4 + 0] * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
      g = (cvals[i * 4 + 1] * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
      b = (cvals[i * 4 + 2] * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
      a = (cvals[i * 4 + 3] * 255.0_f32).round.clamp(0.0_f32, 255.0_f32).to_u8
      out << {t, StaticArray[r, g, b, a]}
    end
    out
  end

  # Detects genuine low-res pixel-art / native-POT textures (`<= 256px` in both axes) so upscaling or 1:1 POT mapping
  # uses crisp nearest-neighbor (`flags=neighbor`), while higher-res photographic textures (`> 256px`) use Lanczos
  # pre-filtering so GS nearest-neighbor screen sampling never skips 1px text strokes.
  def self.should_nearest_scale?(abs_path : String, max_dim : Int32) : Bool
    _ = max_dim
    sw, sh = TexCond.probe_image_size(abs_path)
    return false if sw <= 0 || sh <= 0
    sw <= 256 && sh <= 256
  end

  # Resolves any Godot Texture2D reference (ExtResource image, ExtResource .tres gradient,
  # SubResource GradientTexture1D/2D, NoiseTexture2D, or CompressedTexture2D) to a `.cbt` file.
  def self.bake_texture_ref(
    ref_expr : String?,
    scene : Tscn::SceneDocument,
    out_path : String,
    max_dim : Int32 = 128,
    alpha_cutout : Bool = false,
    nearest_scale : Bool? = nil,
  ) : TexCond::ConditionedInfo?
    ref = extract_ref(ref_expr)
    return nil unless ref
    kind, id = ref

    if kind == "ExtResource"
      ext = scene.ext_resources[id]?
      return nil unless ext
      abs_p = res_to_abs(ext.path)
      if ext.path.ends_with?(".tres") && File.exists?(abs_p)
        tres_doc = Tscn.parse_file(abs_p)
        grad_ref = extract_ref(tres_doc.resource_props["gradient"]?)
        grad_sub = grad_ref ? tres_doc.sub_resources[grad_ref[1]]? : tres_doc.sub_resources.values.find { |s| s.type == "Gradient" }
        stops = parse_gradient_stops(grad_sub)
        from_xy = Tscn.parse_vec2(tres_doc.resource_props["fill_from"]?, {0.0_f32, 0.0_f32})
        to_xy = Tscn.parse_vec2(tres_doc.resource_props["fill_to"]?, {1.0_f32, 0.0_f32})
        return TexCond.bake_gradient_cbt(stops, out_path, 32, 32, from_xy[0], from_xy[1], to_xy[0], to_xy[1])
      elsif File.exists?(abs_p)
        ns = nearest_scale.nil? ? should_nearest_scale?(abs_p, max_dim) : nearest_scale
        return TexCond.condition_to_cbt(abs_p, out_path, max_dim: max_dim, alpha_cutout: alpha_cutout, nearest_scale: ns)
      end
    elsif kind == "SubResource"
      sub = scene.sub_resources[id]?
      return nil unless sub
      case sub.type
      when "GradientTexture1D", "GradientTexture2D"
        grad_ref = extract_ref(sub.props["gradient"]?)
        grad_sub = grad_ref ? scene.sub_resources[grad_ref[1]]? : nil
        stops = parse_gradient_stops(grad_sub)
        is_2d = (sub.type == "GradientTexture2D")
        from_xy = Tscn.parse_vec2(sub.props["fill_from"]?, {0.0_f32, 0.0_f32})
        to_xy = Tscn.parse_vec2(sub.props["fill_to"]?, is_2d ? {0.0_f32, 1.0_f32} : {1.0_f32, 0.0_f32})
        return TexCond.bake_gradient_cbt(stops, out_path, 32, 32, from_xy[0], from_xy[1], to_xy[0], to_xy[1])
      when "NoiseTexture2D"
        return TexCond.bake_noise_cbt(out_path, 128, 128, octaves: 4, base_cells: 6, alpha_from_luma: true)
      when "CompressedTexture2D"
        if lp = sub.props["load_path"]?
          abs_p = res_to_abs(unquote(lp))
          if File.exists?(abs_p) && !abs_p.ends_with?(".ctex")
            ns = nearest_scale.nil? ? should_nearest_scale?(abs_p, max_dim) : nearest_scale
            return TexCond.condition_to_cbt(abs_p, out_path, max_dim: max_dim, alpha_cutout: alpha_cutout, nearest_scale: ns)
          end
        end
      end
    end
    nil
  end

  # Checks whether a Godot skybox_texture is pure black (`default_skybox.tres` or all-zero gradient)
  def self.skybox_is_pure_black?(ref_expr : String?, scene : Tscn::SceneDocument) : Bool
    return true unless ref_expr
    ref = extract_ref(ref_expr)
    return true unless ref
    kind, id = ref
    if kind == "ExtResource"
      ext = scene.ext_resources[id]?
      return true unless ext
      return true if ext.path.includes?("default_skybox.tres")
      return false
    elsif kind == "SubResource"
      sub = scene.sub_resources[id]?
      return true unless sub
      if sub.type.starts_with?("GradientTexture")
        grad_ref = extract_ref(sub.props["gradient"]?)
        grad_sub = grad_ref ? scene.sub_resources[grad_ref[1]]? : nil
        stops = parse_gradient_stops(grad_sub)
        return stops.all? { |_, c| c[0] <= 4_u8 && c[1] <= 4_u8 && c[2] <= 4_u8 }
      end
    end
    false
  end

  # Decodes any audio file into mono Float32 PCM samples in-process via `sol-vin/libffmpeg` (zero external CLI).
  def self.decode_audio_f32(abs_path : String, sample_rate : Int32 = 24_000) : Array(Float32)
    return [] of Float32 unless File.exists?(abs_path)
    FFmpeg::Audio.decode_f32(abs_path, sample_rate: sample_rate, channels: 1)
  end

  # Encodes Float32 mono PCM samples directly into a 24 kHz `.cas` stream file on disk.
  def self.write_f32_to_cas(samples : Array(Float32), out_path : String, sample_rate : Int32 = 24_000, loop_audio : Bool = true) : Float32
    n = ::Math.max(28, samples.size)
    pcm16 = Array(Int16).new(n) do |i|
      v = i < samples.size ? samples[i] : 0.0_f32
      (v.clamp(-1.0_f32, 1.0_f32) * 32767.0_f32).round.to_i.clamp(-32768, 32767).to_i16
    end
    snd = Citrine::Importers::SoundAsset.new(sample_rate, 1, 16, pcm16)
    bitrate = sample_rate >= 24_000 ? 96_000 : 48_000
    cfg = Citrine::Importers::CasConfig.new(bitrate: bitrate, channels: 1, loop_audio: loop_audio)
    bytes = Citrine::Importers::CasEncoder.encode(snd, cfg)
    Dir.mkdir_p(File.dirname(out_path))
    File.write(out_path, bytes)
    samples.size.to_f32 / sample_rate.to_f32
  end

  # Mixes two looping ambient audio files together (e.g. helicopter + radio, music + peepee) into one `.cas`.
  def self.mix_dual_ambient_to_cas(
    primary_path : String,
    secondary_path : String,
    out_path : String,
    primary_gain : Float32 = 0.80_f32,
    secondary_gain : Float32 = 0.55_f32,
    sample_rate : Int32 = 24_000,
  ) : Float32
    a = decode_audio_f32(primary_path, sample_rate)
    b = decode_audio_f32(secondary_path, sample_rate)
    return 0.0_f32 if a.empty? && b.empty?
    if a.empty?
      b.map! { |x| x * secondary_gain }
      return write_f32_to_cas(b, out_path, sample_rate, loop_audio: true)
    end
    return write_f32_to_cas(a, out_path, sample_rate, loop_audio: true) if b.empty?

    len = ::Math.max(a.size, b.size)
    # Cap ambient loop at 180s max so loop stays compact
    len = ::Math.min(len, sample_rate * 180)
    mixed = Array(Float32).new(len) do |i|
      va = a[i % a.size] * primary_gain
      vb = b[i % b.size] * secondary_gain
      (va + vb).clamp(-0.98_f32, 0.98_f32)
    end
    write_f32_to_cas(mixed, out_path, sample_rate, loop_audio: true)
  end

  # Rasterizes a font file (`.ttf`, `.otf`, `.woff`, `.fnt`, `.bdf`) into a trimmed `CBF2` `.cbf` asset, returning GS VRAM bytes.
  def self.bake_font_cbf(
    ttf_abs : String,
    out_cbf : String,
    point_size : Int32 = 20,
    pixel_snap : Bool = false,
    bold : Bool = false,
    contrast_gamma : Float64 = 0.72,
  ) : Int32
    return 0 unless File.exists?(ttf_abs)
    font = FontImp.import_font_file(
      ttf_abs,
      point_size: point_size,
      unicode: true,
      presets: [:ascii, :punctuation],
      pixel_snap: pixel_snap,
      bold: bold,
      contrast_gamma: contrast_gamma,
      max_page_dim: 256,
      max_pages: 1
    )
    Dir.mkdir_p(File.dirname(out_cbf))
    File.write(out_cbf, font.to_cbf)
    font.vram_bytes
  end

  # Decodes audio with linear gain adjustment and encodes to `.vag`, returning `{spu_bytes, duration_sec}`.
  def self.bake_vag_gain(
    src_abs : String,
    dst_abs : String,
    sample_rate : Int32 = 11_025,
    gain : Float32 = 1.0_f32,
    max_dur : Float64? = nil,
  ) : Tuple(Int32, Float32)
    samples = decode_audio_f32(src_abs, sample_rate)
    return {0, 0.0_f32} if samples.empty?
    if md = max_dur
      max_n = (md * sample_rate.to_f64).to_i
      samples = samples[0, ::Math.min(samples.size, max_n)] if max_n > 0
    end
    pcm16 = Array(Int16).new(samples.size) do |i|
      v = (samples[i] * gain).clamp(-0.98_f32, 0.98_f32)
      (v * 32767.0_f32).round.to_i.clamp(-32768, 32767).to_i16
    end
    snd = Citrine::Importers::SoundAsset.new(sample_rate, 1, 16, pcm16)
    vag_bytes = snd.to_vag("sfx", false)
    Dir.mkdir_p(File.dirname(dst_abs))
    File.write(dst_abs, vag_bytes)
    raw_sz = ::Math.max(0, vag_bytes.size - 48)
    {((raw_sz + 63) & ~63), samples.size.to_f32 / sample_rate.to_f32}
  end

  # Decodes audio with linear gain adjustment and encodes to 24 kHz `.cas` stream, returning duration in seconds.
  def self.bake_cas_gain(
    src_abs : String,
    dst_abs : String,
    gain : Float32 = 1.0_f32,
    loop_audio : Bool = true,
    sample_rate : Int32 = 24_000,
  ) : Float32
    samples = decode_audio_f32(src_abs, sample_rate)
    return 0.0_f32 if samples.empty?
    if (gain - 1.0_f32).abs > 0.001_f32
      samples.map! { |x| (x * gain).clamp(-0.98_f32, 0.98_f32) }
    end
    write_f32_to_cas(samples, dst_abs, sample_rate, loop_audio: loop_audio)
  end

  # Packs variable-sized or large-canvas sprite frames onto uniform bottom-aligned cells so feet stay anchored
  # on the ground plane and wide poses never squish horizontally.
  def self.pack_padded_bottom_spritesheet_cbt(
    frame_paths : Array(String),
    output_path : String,
    cols : Int32,
    rows : Int32,
    sheet_width : Int32 = 512,
    sheet_height : Int32 = 512,
    alpha_cutout : Bool = true,
    crop_union_opaque : Bool = false,
    ground_frame_indices : Array(Int32)? = nil,
  ) : Tuple(TexCond::ConditionedInfo, Int32, Int32)
    sw = TexCond.nearest_pot(sheet_width, 32, 512)
    sh = TexCond.nearest_pot(sheet_height, 32, 512)
    cw = ::Math.max(1, sw // ::Math.max(1, cols))
    ch = ::Math.max(1, sh // ::Math.max(1, rows))

    sheet_rgba = Bytes.new(sw * sh * 4, 0_u8)
    canvas_w = cw
    canvas_h = ch

    if crop_union_opaque && !frame_paths.empty?
      base_w, base_h = TexCond.probe_image_size(frame_paths[0])
      ux0 = base_w
      uy0 = base_h
      ux1 = 0
      uy1 = 0
      ground_y1 = 0

      frame_paths.each_with_index do |fp, idx|
        if cr = TexCond.detect_opaque_crop(fp)
          ux0 = cr.x if cr.x < ux0
          uy0 = cr.y if cr.y < uy0
          x1 = cr.x + cr.width - 1
          y1 = cr.y + cr.height - 1
          ux1 = x1 if x1 > ux1
          uy1 = y1 if y1 > uy1
          if gf = ground_frame_indices
            ground_y1 = y1 if gf.includes?(idx) && y1 > ground_y1
          else
            ground_y1 = y1 if y1 > ground_y1
          end
        end
      end

      # Anchor bottom of union crop to ground frames' feet so standing/walking birds sit flush on y = floor!
      eff_y1 = ground_y1 > uy0 ? ground_y1 : uy1
      ux0 = (ux0 - 2).clamp(0, base_w - 1)
      uy0 = (uy0 - 2).clamp(0, base_h - 1)
      ux1 = (ux1 + 2).clamp(ux0, base_w - 1)
      eff_y1 = (eff_y1 + 1).clamp(uy0, base_h - 1)
      canvas_w = ::Math.max(8, ux1 - ux0 + 1)
      canvas_h = ::Math.max(8, eff_y1 - uy0 + 1)

      frame_paths.each_with_index do |fp, idx|
        break if idx >= cols * rows
        cx = (idx % cols) * cw
        cy = (idx // cols) * ch
        if tup = FFmpeg::Image.decode_rgba(
             fp,
             target_w: cw,
             target_h: ch,
             scale: FFmpeg::ScaleAlgo::Lanczos,
             crop_x: ux0,
             crop_y: uy0,
             crop_w: canvas_w,
             crop_h: canvas_h
           )
          raw, _, _ = tup
          if raw.size >= cw * ch * 4
            ch.times do |ry|
              sheet_rgba[((cy + ry) * sw + cx) * 4, cw * 4].copy_from(raw[ry * cw * 4, cw * 4])
            end
          end
        end
      end
    else
      max_w = 16
      max_h = 16
      frame_paths.each do |fp|
        fw, fh = TexCond.probe_image_size(fp)
        max_w = fw if fw > max_w
        max_h = fh if fh > max_h
      end
      canvas_w = max_w
      canvas_h = max_h

      frame_paths.each_with_index do |fp, idx|
        break if idx >= cols * rows
        cx = (idx % cols) * cw
        cy = (idx // cols) * ch
        # Pad horizontally centered (`0.5`) and bottom-aligned (`1.0`) onto `max_w x max_h` before scaling to cell
        sc_algo = alpha_cutout ? FFmpeg::ScaleAlgo::Lanczos : FFmpeg::ScaleAlgo::Bilinear
        if raw = FFmpeg::Image.pad_canvas_and_scale_rgba(fp, max_w, max_h, cw, ch, scale: sc_algo, align_x: 0.5, align_y: 1.0)
          if raw.size >= cw * ch * 4
            ch.times do |ry|
              sheet_rgba[((cy + ry) * sw + cx) * 4, cw * 4].copy_from(raw[ry * cw * 4, cw * 4])
            end
          end
        end
      end
    end

    tex, translucent = TexCond.quantize_psmt8_adaptive(sheet_rgba, sw, sh, alpha_cutout: alpha_cutout)
    Dir.mkdir_p(File.dirname(output_path))
    File.write(output_path, tex.to_cbt)
    info = TexCond::ConditionedInfo.new(canvas_w, canvas_h, sw, sh, tex.vram_bytes, translucent)
    {info, canvas_w, canvas_h}
  end

  # Slices horizontal strip frames into a POT sprite-sheet `.cbt` AND bakes an exact RGB-inverted (`1.0 - rgb`) twin `.cbt`.
  def self.bake_strip_and_inverted_cbts(
    src_abs : String,
    frame_w : Int32,
    frame_h : Int32,
    frame_xs : Array(Int32),
    cols : Int32,
    rows : Int32,
    sheet_w : Int32,
    sheet_h : Int32,
    out_norm : String,
    out_inv : String,
  ) : Int32
    sw = TexCond.nearest_pot(sheet_w, 16, 512)
    sh = TexCond.nearest_pot(sheet_h, 16, 512)
    cw = ::Math.max(1, sw // ::Math.max(1, cols))
    ch = ::Math.max(1, sh // ::Math.max(1, rows))
    norm_rgba = Bytes.new(sw * sh * 4, 0_u8)

    frame_xs.each_with_index do |fx, idx|
      break if idx >= cols * rows
      cx = (idx % cols) * cw
      cy = (idx // cols) * ch
      if tup = FFmpeg::Image.decode_rgba(
           src_abs,
           target_w: cw,
           target_h: ch,
           scale: FFmpeg::ScaleAlgo::Point,
           crop_x: fx,
           crop_y: 0,
           crop_w: frame_w,
           crop_h: frame_h
         )
        raw, _, _ = tup
        if raw.size >= cw * ch * 4
          ch.times do |ry|
            norm_rgba[((cy + ry) * sw + cx) * 4, cw * 4].copy_from(raw[ry * cw * 4, cw * 4])
          end
        end
      end
    end

    inv_rgba = Bytes.new(sw * sh * 4, 0_u8)
    px_cnt = sw * sh
    px_cnt.times do |i|
      b = i << 2
      inv_rgba[b] = 255_u8 &- norm_rgba[b]
      inv_rgba[b + 1] = 255_u8 &- norm_rgba[b + 1]
      inv_rgba[b + 2] = 255_u8 &- norm_rgba[b + 2]
      inv_rgba[b + 3] = norm_rgba[b + 3]
    end

    t_norm, _ = TexCond.quantize_psmt8_adaptive(norm_rgba, sw, sh, alpha_cutout: false)
    t_inv, _ = TexCond.quantize_psmt8_adaptive(inv_rgba, sw, sh, alpha_cutout: false)
    Dir.mkdir_p(File.dirname(out_norm))
    File.write(out_norm, t_norm.to_cbt)
    File.write(out_inv, t_inv.to_cbt)
    t_norm.vram_bytes + t_inv.vram_bytes
  end

  # Maps a Godot 4 `Control` (`TextureRect` / `Label` / `RichTextLabel`) from the 1152x648 project viewport
  # to exact PlayStation 2 `640x448` screen coordinates `(x, y, w, h)`.
  def self.compute_control_ps2_rect(
    node : Tscn::SceneNode,
    is_label : Bool = false,
    def_w : Int32 = 0,
    def_h : Int32 = 0,
  ) : Tuple(Int32, Int32, Int32, Int32)
    preset = node.props["anchors_preset"]?.try(&.strip.to_i?) || 0
    al, at, ar, ab = case preset
                     when  1 then {1.0_f32, 0.0_f32, 1.0_f32, 0.0_f32}
                     when  2 then {0.0_f32, 1.0_f32, 0.0_f32, 1.0_f32}
                     when  3 then {1.0_f32, 1.0_f32, 1.0_f32, 1.0_f32}
                     when  4 then {0.0_f32, 0.5_f32, 0.0_f32, 0.5_f32}
                     when  5 then {0.5_f32, 0.0_f32, 0.5_f32, 0.0_f32}
                     when  6 then {1.0_f32, 0.5_f32, 1.0_f32, 0.5_f32}
                     when  7 then {0.5_f32, 1.0_f32, 0.5_f32, 1.0_f32}
                     when  8 then {0.5_f32, 0.5_f32, 0.5_f32, 0.5_f32}
                     when 10 then {0.0_f32, 0.0_f32, 1.0_f32, 0.0_f32}
                     when 12 then {0.0_f32, 1.0_f32, 1.0_f32, 1.0_f32}
                     when 14 then {0.0_f32, 0.5_f32, 1.0_f32, 0.5_f32}
                     when 15 then {0.0_f32, 0.0_f32, 1.0_f32, 1.0_f32}
                     else         {0.0_f32, 0.0_f32, 0.0_f32, 0.0_f32}
                     end

    al = node.props["anchor_left"]?.try(&.strip.to_f32?) || al
    at = node.props["anchor_top"]?.try(&.strip.to_f32?) || at
    ar = node.props["anchor_right"]?.try(&.strip.to_f32?) || ar
    ab = node.props["anchor_bottom"]?.try(&.strip.to_f32?) || ab

    ol = node.props["offset_left"]?.try(&.strip.to_f32?) || 0.0_f32
    ot = node.props["offset_top"]?.try(&.strip.to_f32?) || 0.0_f32
    or_ = node.props["offset_right"]?.try(&.strip.to_f32?) || 0.0_f32
    ob = node.props["offset_bottom"]?.try(&.strip.to_f32?) || 0.0_f32

    x0 = al * 1152.0_f32 + ol
    y0 = at * 648.0_f32 + ot
    x1 = ar * 1152.0_f32 + or_
    y1 = ab * 648.0_f32 + ob

    rw = x1 - x0
    rh = y1 - y0
    rw = def_w.to_f32 if rw <= 1.0_f32 && def_w > 0
    rh = def_h.to_f32 if rh <= 1.0_f32 && def_h > 0
    rw = 200.0_f32 if rw <= 1.0_f32
    rh = 100.0_f32 if rh <= 1.0_f32

    sc = Tscn.parse_vec2(node.props["scale"]?, {1.0_f32, 1.0_f32})
    piv_x, piv_y = if pr_str = node.props["pivot_offset_ratio"]?
                     pr = Tscn.parse_vec2(pr_str, {0.0_f32, 0.0_f32})
                     {rw * pr[0], rh * pr[1]}
                   elsif po_str = node.props["pivot_offset"]?
                     Tscn.parse_vec2(po_str, {0.0_f32, 0.0_f32})
                   else
                     {0.0_f32, 0.0_f32}
                   end

    gx = x0 + piv_x * (1.0_f32 - sc[0])
    gy = y0 + piv_y * (1.0_f32 - sc[1])
    gw = rw * sc[0]
    gh = rh * sc[1]

    kx = 640.0_f32 / 1152.0_f32
    ky = 448.0_f32 / 648.0_f32
    stretch = node.props["stretch_mode"]?.try(&.strip.to_i?) || 0

    if preset == 15 && gw >= 1100.0_f32 && gh >= 600.0_f32
      return {0, 0, 640, 448}
    end

    if is_label || gw >= 450.0_f32
      pw = (gw * kx).round.to_i.clamp(16, 640)
      px = if !is_label && (al - 0.5_f32).abs < 0.02_f32 && (ar - 0.5_f32).abs < 0.02_f32 && ((gx + gw * 0.5_f32) - 576.0_f32).abs < 12.0_f32
             (640 - pw) // 2
           else
             (gx * kx).round.to_i
           end
      py = (gy * ky).round.to_i
      uniform_tex = !is_label && (stretch == 4 || stretch == 5 || ((sc[0] - sc[1]).abs < 0.02_f32 && gw < 1050.0_f32))
      ph = if uniform_tex
             src_aspect = (def_w > 0 && def_h > 0 && (rw * def_h - rh * def_w).abs < rw * 4.0_f32) ? (def_h.to_f32 / def_w.to_f32) : (gh / ::Math.max(1.0_f32, gw))
             (pw.to_f32 * src_aspect).round.to_i.clamp(12, 448)
           else
             (gh * ky).round.to_i.clamp(16, 448)
           end
      {px, py, pw, ph}
    else
      # Preserve square/portrait image aspect ratio on compact overlays (`u_scale = 0.64`)
      u_scale = 0.64_f32
      pw = (gw * u_scale).round.to_i.clamp(16, 640)
      ph = (gh * u_scale).round.to_i.clamp(16, 448)
      px = if (al - 0.5_f32).abs < 0.02_f32 && (ar - 0.5_f32).abs < 0.02_f32 && ((gx + gw * 0.5_f32) - 576.0_f32).abs < 12.0_f32
             (640 - pw) // 2
           else
             (gx * kx).round.to_i
           end
      py = if (at - 1.0_f32).abs < 0.02_f32 && (ab - 1.0_f32).abs < 0.02_f32
             b_margin = ((648.0_f32 - (gy + gh)) * ky).round.to_i
             448 - b_margin - ph
           elsif (at - 0.5_f32).abs < 0.02_f32 && (ab - 0.5_f32).abs < 0.02_f32 && ((gy + gh * 0.5_f32) - 324.0_f32).abs < 12.0_f32
             (448 - ph) // 2
           else
             (gy * ky).round.to_i
           end
      {px, py, pw, ph}
    end
  end

  # Assembles, deduplicates materials, transforms, subdivides, and merges static 3D room geometry into one `CBM2` model.
  class ModelAssembler
    getter materials : Array(Citrine::Importers::Material)
    getter mat_lookup : Hash(String, Int32)
    getter tex_cache : Hash(String, Tuple(String, Int32)) # source_key => {short_cbt_name, vram_bytes}
    getter meshes_by_mat : Hash(Int32, Array(Citrine::Importers::Mesh))
    getter out_dir : String
    getter max_tex_dim : Int32
    getter wall_tex_dim : Int32
    getter spatial_split : Bool
    property total_vram_bytes : Int32
    property tex_counter : Int32

    def initialize(@out_dir : String, @max_tex_dim : Int32 = 256, wall_tex_dim : Int32? = nil, @spatial_split : Bool = false)
      @wall_tex_dim = wall_tex_dim || ::Math.min(512, @max_tex_dim * 2)
      @materials = [] of Citrine::Importers::Material
      @mat_lookup = Hash(String, Int32).new
      @tex_cache = Hash(String, Tuple(String, Int32)).new
      @meshes_by_mat = Hash(Int32, Array(Citrine::Importers::Mesh)).new
      @total_vram_bytes = 0
      @tex_counter = 0
    end

    def ensure_cbt_from_file(abs_path : String, alpha_cutout : Bool = false, dim_override : Int32? = nil) : String
      eff_dim = dim_override || @max_tex_dim
      # Hero window views in `starting_room` get promoted to 256x256 while small furniture props stay 128x128
      if dim_override.nil? && abs_path.downcase.gsub('\\', '/').includes?("starting_room/walls/window")
        eff_dim = 256
      end
      key = "file:#{abs_path}:#{alpha_cutout}:#{eff_dim}"
      if cached = @tex_cache[key]?
        return cached[0]
      end
      short_name = sprintf("m%02d.cbt", @tex_counter)
      @tex_counter += 1
      out_p = File.join(@out_dir, short_name)
      ns = SoloOasisAssetTools.should_nearest_scale?(abs_path, eff_dim)
      info = TexCond.condition_to_cbt(abs_path, out_p, max_dim: eff_dim, alpha_cutout: alpha_cutout, nearest_scale: ns)
      @total_vram_bytes += info.vram_bytes
      @tex_cache[key] = {short_name, info.vram_bytes}
      short_name
    end

    def ensure_cbt_from_ref(ref_expr : String?, scene : Tscn::SceneDocument, cache_tag : String, alpha_cutout : Bool = false, dim_override : Int32? = nil) : String
      return "" unless ref_expr
      eff_dim = dim_override || @max_tex_dim
      if dim_override.nil?
        if ref = SoloOasisAssetTools.extract_ref(ref_expr)
          if ref[0] == "ExtResource"
            if ext = scene.ext_resources[ref[1]]?
              eff_dim = 256 if ext.path.downcase.includes?("starting_room/walls/window")
            end
          end
        end
      end
      key = "ref:#{cache_tag}:#{ref_expr}:#{alpha_cutout}:#{eff_dim}"
      if cached = @tex_cache[key]?
        return cached[0]
      end
      short_name = sprintf("m%02d.cbt", @tex_counter)
      @tex_counter += 1
      out_p = File.join(@out_dir, short_name)
      if info = SoloOasisAssetTools.bake_texture_ref(ref_expr, scene, out_p, max_dim: eff_dim, alpha_cutout: alpha_cutout)
        @total_vram_bytes += info.vram_bytes
        @tex_cache[key] = {short_name, info.vram_bytes}
        short_name
      else
        @tex_counter -= 1
        ""
      end
    end

    def ensure_cbt_from_embedded_bytes(
      img_bytes : Bytes,
      cache_tag : String,
      alpha_cutout : Bool = false,
      nearest_scale : Bool = false,
      dim_override : Int32? = nil,
    ) : String
      return "" if img_bytes.empty?
      eff_dim = dim_override || @max_tex_dim
      key = "embed:#{cache_tag}:#{img_bytes.size}:#{alpha_cutout}:#{nearest_scale}:#{eff_dim}"
      if cached = @tex_cache[key]?
        return cached[0]
      end
      tup = FFmpeg::Image.decode_memory_rgba(img_bytes, scale: FFmpeg::ScaleAlgo::Point)
      return "" unless tup
      raw_rgba, sw, sh = tup
      tw = TexCond.nearest_pot(::Math.min(sw, eff_dim), 16, eff_dim)
      th = TexCond.nearest_pot(::Math.min(sh, eff_dim), 16, eff_dim)
      use_near = nearest_scale || (sw <= 256 && sh <= 256)
      scaled = if tw == sw && th == sh
                 raw_rgba
               else
                 FFmpeg::Image.scale_rgba(raw_rgba, sw, sh, tw, th, use_near ? FFmpeg::ScaleAlgo::Point : FFmpeg::ScaleAlgo::Lanczos) || raw_rgba
               end
      short_name = sprintf("m%02d.cbt", @tex_counter)
      @tex_counter += 1
      out_p = File.join(@out_dir, short_name)
      tex, _ = TexCond.quantize_psmt8_adaptive(scaled, tw, th, alpha_cutout: alpha_cutout)
      Dir.mkdir_p(File.dirname(out_p))
      File.write(out_p, tex.to_cbt)
      @total_vram_bytes += tex.vram_bytes
      @tex_cache[key] = {short_name, tex.vram_bytes}
      short_name
    end

    def ensure_material(
      tex_rel : String,
      color : StaticArray(UInt8, 4) = StaticArray[255_u8, 255_u8, 255_u8, 255_u8],
      cull_mode : UInt8 = 0_u8,
      blend_mode : UInt8 = 0_u8,
      nearest_filter : Bool = false,
      clamp_u : Bool = false,
      clamp_v : Bool = false,
      alpha_mask : Bool = false,
      alpha_cutoff : UInt8 = 16_u8,
      unlit : Bool = false,
    ) : Int32
      mkey = "#{tex_rel}|#{color[0]},#{color[1]},#{color[2]},#{color[3]}|#{cull_mode}|#{blend_mode}|#{nearest_filter}|#{clamp_u}|#{clamp_v}|#{alpha_mask}|#{alpha_cutoff}|#{unlit}"
      if idx = @mat_lookup[mkey]?
        return idx
      end
      idx = @materials.size
      @materials << Citrine::Importers::Material.new(
        name: sprintf("mat_%02d", idx),
        texture_path: tex_rel,
        diffuse_color: color,
        cull_mode: cull_mode,
        blend_mode: blend_mode,
        nearest_filter: nearest_filter,
        clamp_u: clamp_u,
        clamp_v: clamp_v,
        alpha_mask: alpha_mask,
        alpha_cutoff: alpha_cutoff,
        unlit: unlit
      )
      @mat_lookup[mkey] = idx
      idx
    end

    def add_mesh(src_mesh : Citrine::Importers::Mesh, mat_idx : Int32, world_mat : StaticArray(Float32, 16)? = nil) : Nil
      return if src_mesh.indices.size < 3
      wm = world_mat || Tscn.identity_mat4
      bucket_key = if @spatial_split && src_mesh.bounds.max_x - src_mesh.bounds.min_x < 16.0_f32
                     cx = wm[12]
                     cz = wm[14]
                     quad = (cx >= 0.0_f32 ? 1 : 0) + (cz >= 0.0_f32 ? 2 : 0)
                     (mat_idx << 3) | (quad + 1)
                   else
                     mat_idx << 3
                   end
      buckets = (@meshes_by_mat[bucket_key] ||= [] of Citrine::Importers::Mesh)

      # Find or open a target mesh bucket with room for src_mesh vertices & indices
      target = buckets.last?
      if target.nil? || (target.vertex_count + src_mesh.vertex_count > 12_000) || (target.index_count + src_mesh.index_count > 18_000)
        target = Citrine::Importers::Mesh.new("batch_m#{mat_idx}_q#{bucket_key & 7}_#{buckets.size}", mat_idx)
        buckets << target
      end

      MeshImp.transform_and_append!(target, src_mesh, wm)
    end

    def build_model(name : String, subdivide_edge : Float32 = 6.0_f32) : Citrine::Importers::Model
      mdl = Citrine::Importers::Model.new(name)
      mdl.materials.concat(@materials)
      @meshes_by_mat.keys.sort!.each do |midx|
        @meshes_by_mat[midx].each do |m|
          next if m.indices.size < 3
          MeshImp.subdivide_large_triangles!(m, max_edge: subdivide_edge, max_passes: 3) if subdivide_edge > 0.0_f32
          mdl.meshes << m
        end
      end
      mdl.recalculate_bounds
      mdl
    end
  end
end
