#--------------------------------------------------------------------------
# * Add "Ruby" directory to load path and import archipelago_rb
#--------------------------------------------------------------------------
    def bs2r_sanitize_windows_path(path)
        return path unless path.is_a?(String)
        parts = path.split(/([\/\\])/)
        parts.each_with_index do |part, idx|
            next if idx == 0
            next if part == "/" || part == "\\"
            parts[idx] = part.gsub(/[:*?"<>|]/, "_")
        end
        parts.join
    end

    class << Dir
        alias bs2r_dir_mkdir mkdir
        def mkdir(path, *rest)
            sanitized_path = bs2r_sanitize_windows_path(path)
            begin
                bs2r_dir_mkdir(sanitized_path, *rest)
            rescue Errno::EEXIST
                0
            end
        end
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    class << File
        alias bs2r_file_open open
        def open(path, *rest, **kwargs, &block)
            sanitized_path = bs2r_sanitize_windows_path(path)
            if kwargs.empty?
                bs2r_file_open(sanitized_path, *rest, &block)
            else
                bs2r_file_open(sanitized_path, *rest, **kwargs, &block)
            end
        end

        alias bs2r_file_new new
        def new(path, *rest, **kwargs)
            sanitized_path = bs2r_sanitize_windows_path(path)
            if kwargs.empty?
                bs2r_file_new(sanitized_path, *rest)
            else
                bs2r_file_new(sanitized_path, *rest, **kwargs)
            end
        end
    end

    ruby_directory = File.join(Dir.pwd, "Ruby")
    is_mac = defined?(System) && System.respond_to?(:is_mac?) && System.is_mac?
    $:.push(ruby_directory) unless is_mac
    if File.directory?(ruby_directory)
        Dir.glob(File.join(ruby_directory, '**', '*')).each do |path|
            $:.push(path) if File.directory?(path)
        end
    end
    require 'archipelago_rb'
    require 'io/console'
    require 'json'

    require 'fileutils'
    if defined?(::Archipelago::Client::Data)
        class ::Archipelago::Client::Data
            def bs2_safe_game_dir(game)
                File.join(@data_folder, game.to_s.gsub(/[<>:"\/\\|?*]/, ''))
            end

            def import_datapackages
                datapackages_to_update = []
                @game_data["datapackage_checksums"].each do |game, checksum|
                    game_dir = bs2_safe_game_dir(game)
                    json_path = File.join(game_dir, "#{checksum}.json")
                    begin
                        FileUtils.mkdir_p(game_dir) unless Dir.exist?(game_dir)
                    rescue StandardError
                    end
                    if !File.exist?(json_path)
                        datapackages_to_update << game
                    else
                        begin
                            raw = File.read(json_path).sub("\xEF\xBB\xBF".force_encoding("UTF-8"), '')
                            parsed = JSON.parse(raw)
                            raise JSON::ParserError, "datapackage is not an object" unless parsed.is_a?(Hash)
                            @datapackages[game] = parsed
                        rescue StandardError
                            @datapackages.delete(game)
                            datapackages_to_update << game
                        end
                    end
                end
                datapackages_to_update
            end

            def update_datapackages(datapackage)
                datapackage["data"]["games"].each do |game, datapak|
                    @datapackages[game] = datapak
                    begin
                        game_dir = bs2_safe_game_dir(game)
                        FileUtils.mkdir_p(game_dir)
                        json_path = File.join(game_dir, "#{datapak["checksum"]}.json")
                        tmp_path = json_path + ".tmp"
                        File.open(tmp_path, 'w') { |file| file.puts datapak.to_json }
                        File.delete(json_path) if File.exist?(json_path)
                        File.rename(tmp_path, json_path)
                    rescue StandardError => e
                        puts "[Archipelago_Combined] Could not cache datapackage for #{game}: #{e.message}"
                    end
                end
            end
        end
    end

#==============================================================================
#==============================================================================
    class Hash
        unless method_defined?(:index)
            def index(value)
                key(value)
            end
        end
    end

#==============================================================================
# ** CONSOLE SPAM FILTER
#==============================================================================
    SPAM_FILTER_PATTERN = "BUG: Bitmap drawText with outline and translucent text is broken"

    class << $stdout
        alias bs2_filter_puts puts
        def puts(*args)
            return if args.length == 1 && args[0].to_s.include?(SPAM_FILTER_PATTERN)
            bs2_filter_puts(*args)
        end

        alias bs2_filter_write write
        def write(*args)
            return 0 if args.length == 1 && args[0].to_s.include?(SPAM_FILTER_PATTERN)
            bs2_filter_write(*args)
        end
    end

#==============================================================================
# ** AP ACTIVITY LOG FILE
#==============================================================================
    AP_ACTIVITY_LOG_FILE = "archipelago_activity.log"

#==============================================================================
# ** CONFIGURATION
#==============================================================================
    $archipelago_gamename = "BLACK SOULS II"
    $archipelago_items_handling = Archipelago::ItemsHandlingFlags::REMOTE_ALL
    $load_autoconnect = true
    $receive_items_outside_map = false

    progressive_methods = {}
    receiveditem_methods = {}

    $name_based_receiveditem_methods = {
        'Mist Crash Chamber' => '$game_switches[1101] = true',
        'Mist Fuming Forest' => '$game_switches[1102] = true',
        'Mist Spore Forest' => '$game_switches[1103] = true',
        'Mist Dodgson Bridge' => '$game_switches[1104] = true',
        'Mist Liddell Cemetary' => '$game_switches[1105] = true',
        'Mist Pond of Bloody Tears' => '$game_switches[1106] = true',
        'Mist Mental Ward' => '$game_switches[1107] = true',
        'Mist Mushroom Village' => '$game_switches[1108] = true',
        'Mist Library Dream' => '$game_switches[1109] = true',
        'Mist Upper Lutwidge Town' => '$game_switches[1110] = true',
        'Mist Slaughterhouse' => '$game_switches[1111] = true',
        'Mist Billingsgate Fish Market' => '$game_switches[1112] = true',
        'Mist Ox Ward University' => '$game_switches[1113] = true',
        'Mist Sick Clock Tower' => '$game_switches[1114] = true',
        "Mist Jubjub's Nest" => '$game_switches[1115] = true',
        'Mist Riverside' => '$game_switches[1116] = true',
        'Mist Red Castle Frissel' => '$game_switches[1117] = true',
        "Mist Duchess' Mansion" => '$game_switches[1118] = true',
        'Mist Infinite Food' => '$game_switches[1119] = true',
        'Mist Queensland' => '$game_switches[1120] = true',
        'Mist Deep Sea' => '$game_switches[1121] = true',
        'Mist Crimean Nursing Graveyard' => '$game_switches[1122] = true',
        'Mist Florence Arena' => '$game_switches[1123] = true',
        'Mist Windless Valley' => '$game_switches[1124] = true',
        'Mist Black Knight Arena' => '$game_switches[1125] = true',
        'Mist White Castletown' => '$game_switches[1126] = true',
        "Mist Jabberwock's Lair" => '$game_switches[1127] = true',
        'Covenant: Node' => '$game_switches[1150] = true',
        'Covenant: Bill' => '$game_switches[1151] = true',
        'Covenant: Dodo' => '$game_switches[1152] = true',
        'Covenant: Tweedledee & Tweedledum' => '$game_switches[1153] = true; $game_switches[1154] = true',
        'Covenant: Shisha' => '$game_switches[1155] = true',
        'Covenant: Mock Turtle' => '$game_switches[1157] = true',
        'Covenant: Walrus' => '$game_switches[1158] = true',
        'Covenant: Queen of Hearts' => '$game_switches[1159] = true',
        'Covenant: Hatta' => '$game_switches[1160] = true',
        'Covenant: Maid Victoria' => '$game_switches[1161] = true',
        'Covenant: Best Girl Prickett' => '$game_switches[1162] = true',
        'Covenant: Kuti' => '$game_switches[1163] = true',
        'Covenant: Bandersnatch' => '$game_switches[1164] = true',
        'Covenant: Sho' => '$game_switches[1165] = true',
        'Entered Rabbit Hole' => 'nil',
        'Through Oxward Gate' => 'nil',
        'Door to Elizabeth' => 'nil',
        'Door to PoF' => 'nil',
        'Alice Flame CR' => 'nil',
        'Alice Flame BoG' => 'nil',
        'Alice Flame RCF' => 'nil',
        'Alice Flame OWU' => 'nil',
        'Alice Flame ETP' => 'nil',
        'Alice Flame QL' => 'nil',
        'Red Hood Met 1' => 'nil',
        'Red Hood Met 2' => 'nil',
        'Red Hood Met 3' => 'nil',
        'Red Hood Met 4' => 'nil',
        'Red Hood Met 5' => 'nil',
        'Red Hood Met 6' => 'nil',
        'Red Hood Met 7' => 'nil',
        'Red Hood Met 8' => 'nil',
        'Red Hood Met 9' => 'nil',
        'Red Hood Met 10' => 'nil',
        'Ending G Obtainable' => 'nil',
        'Past the Whale' => 'nil',
        'Progression 1' => 'nil',
        'Progression 2' => 'nil',
        'Progression 3' => 'nil',
        'Progression 4' => 'nil',
        'Progression 5' => 'nil',
        'Progression 6' => 'nil',
        'Progression 7' => 'nil',
        'Progression 8' => 'nil',
        'Progression 9' => 'nil',
        'Progression 10' => 'nil',
        'Ending G Achieved' => 'nil',
    }

    $ap_excluded_item_names = [
        "Herb Flask",
        "Herb Flask (M)",
        "Bloody Key",
        "Lamp Spark",
        "Black Rabbit Ring",
    ]

    $ringlink_enabled = false
    $ringlink_gold_per_ring = 100

#==============================================================================
# ** CODE -- setup helpers (unchanged from Archipelago_RGSS3)
#==============================================================================
    def get_rng_from_str(string)
        range_regex = /\((\d+)(\.{2,3})(\d+)\)/
        ranges = []
        string.scan(range_regex) do |match|
            start_value = match[0].to_i
            end_value = match[2].to_i
            inclusive = match[1] == '..'
            ranges << (inclusive ? (start_value..end_value) : (start_value...end_value))
        end
        ranges.empty? ? false : ranges
    end

    def replace_rng_with_pl(string)
        range_regex = /\((\d+)(\.{2,3})(\d+)\)/
        ranges = string.scan(range_regex)
        string = string.gsub(range_regex, "\uFFFC") if ranges.any?
        return string
    end

    def replace_pl_with_int(string, ints)
        i = -1
        modified_string = string.gsub(/\uFFFC/) do |match|
            i += 1
            ints[i]
        end
        return modified_string
    end

    def expand_progressive_methods(progressive_methods)
        expanded_progressive_methods = {}
        progressive_methods.each do |key, value|
            iterate_to = 0
            pro_method_array = []
            value.each do |pro_method|
                ranges = get_rng_from_str(pro_method)
                if ranges
                    modding_string = replace_rng_with_pl(pro_method)
                    ranges.each do |range|
                        iterate_to = range.to_a.length if (iterate_to == 0) || (range.to_a.length < iterate_to)
                    end
                    iterate_to.times do |i|
                        ints_to_add = []
                        ranges.each { |range| ints_to_add << (range.to_a[i]) }
                        pro_method_array << replace_pl_with_int(modding_string, ints_to_add)
                    end
                else
                    pro_method_array << pro_method
                end
            end
            expanded_progressive_methods[key] = pro_method_array
        end
        expanded_progressive_methods
    end

    def expand_receiveditem_methods(receiveditem_methods)
        expanded_receiveditem_methods = {}
        receiveditem_methods.each do |key, value|
            if key.is_a?(Range)
                ranges = get_rng_from_str(value)
                if ranges
                    modding_string = replace_rng_with_pl(value)
                    key.each_with_index do |v, i|
                        ints_to_add = []
                        ranges.each { |range| ints_to_add << (range.to_a[i]) }
                        expanded_receiveditem_methods[v] = replace_pl_with_int(modding_string, ints_to_add)
                    end
                else
                    key.each { |v| expanded_receiveditem_methods[v] = value }
                end
            else
                expanded_receiveditem_methods[key] = value
            end
        end
        expanded_receiveditem_methods
    end

    $expanded_progressive_methods = expand_progressive_methods(progressive_methods)
    $expanded_receiveditem_methods = expand_receiveditem_methods(receiveditem_methods)

    $progressive_counts = {}
    def progressive(key)
        if $expanded_progressive_methods.include?(key)
            $progressive_counts[key] = 0 unless $progressive_counts.include?(key)
            eval_target = $expanded_progressive_methods[key].fetch($progressive_counts[key], "puts \"[Archipelago_Combined] No defined method for index #{$progressive_counts[key]} in key #{key}!\"")
            eval(eval_target)
            $progressive_counts[key] += 1
        else
            puts "[Archipelago_Combined] Key \"#{key}\" not found in progressive_methods!"
        end
    end

    def text_input(prompt)
        Input.update; Graphics.update
        text = ""
        Input.text_input = true
        until Input.triggerex?(:RETURN)
            if Input.pressex?(:LCTRL) || Input.pressex?(:RCTRL)
                Input.clipboard = text if Input.triggerex?(:C)
                text << Input.clipboard if Input.triggerex?(:V)
            elsif Input.triggerex?(:BACKSPACE) || Input.timeex?(:BACKSPACE) >= 0.75
                text = text.chop
            else
                got = Input.gets
                text << got unless got.nil? || got.empty?
            end
            Input.update; Graphics.update
            $stdout.clear_screen
            puts "#{prompt} #{text}"
        end
        Input.text_input = false
        $stdout.clear_screen
        return text
    end

    def get_connect_details
        cfg = $ap_form_connect
        if cfg.nil? && File.exist?(ap_config_path)
            cfg = ap_read_connect_config
        end
        if cfg.nil?
            puts "[Archipelago_Combined] archipelago.json not found in game directory!"
            puts "[Archipelago_Combined] Use the Archipelago entry on the title menu, or create it with hostname, port, name and password fields."
            return
        end
        host, port = ap_normalize_server(cfg["hostname"], cfg["port"])
        host = "archipelago.gg" if host.empty?
        $archipelago.connect_info["hostname"] = host
        $archipelago.connect_info["port"] = port.to_i
        $archipelago.connect_info["name"] = cfg["name"].to_s
        $archipelago.connect_info["password"] = cfg["password"].to_s
    end

    class Scene_APConnectInput < Scene_Base
        def start
            super
            draw_image
        end
        def post_start
            super
            if begin_text_input
                SceneManager.goto(Scene_Map)
            else
                $ap_returning_from_connect_form = true
                SceneManager.goto(Scene_Title)
            end
        end
        def draw_image
            @pic = Sprite.new
            @pic.bitmap = Cache.custom("Pictures/text_input")
        end
        def begin_text_input
            get_connect_details
            ci = $archipelago.connect_info
            reason = nil
            reason = "The server address is empty." if ci["hostname"].to_s.strip.empty?
            reason ||= "The port isn't valid. Enter the port shown on the Archipelago room page (a number from 1 to 65535)." unless ci["port"].to_i.between?(1, 65535)
            reason ||= "The slot name is empty." if ci["name"].to_s.strip.empty?
            if reason
                $ap_connect_notice = reason
                return false
            end
            begin
                $archipelago.connect
                true
            rescue StandardError => e
                $ap_connect_notice = "Couldn't start the connection: #{e.class}: #{e.message}"[0, 200]
                false
            end
        end
        def update
            super
        end
    end

    module Archipelago
        class Client
            def get_connect
                if $ap_vanilla
                    SceneManager.goto(Scene_Map)
                    return
                end
                SceneManager.call(Scene_APConnectInput) unless @client_connect_status == Archipelago::ConnectStatus::CONNECTED
            end
        end
    end

#==============================================================================
# ** IN-GAME ARCHIPELAGO CONNECTION SCREEN
#==============================================================================
    AP_CONNECT_CONFIG_FILE = "archipelago.json"
    AP_CONNECT_TEST_TIMEOUT = 20

    def ap_config_path
        File.join(Dir.pwd, AP_CONNECT_CONFIG_FILE)
    end

    def ap_read_json_file(path)
        data = JSON.parse(File.read(path).sub("\u{FEFF}", ""))
        data.is_a?(Hash) ? data : {}
    end

    def ap_read_connect_config
        cfg = {"hostname" => "archipelago.gg", "port" => "", "name" => "", "password" => ""}
        path = ap_config_path
        if File.exist?(path)
            begin
                data = ap_read_json_file(path)
                %w[hostname port name password].each do |key|
                    cfg[key] = data[key].to_s unless data[key].nil?
                end
                cfg["hostname"] = "archipelago.gg" if cfg["hostname"].strip.empty?
            rescue StandardError => e
                puts "[Archipelago_Combined] Couldn't read archipelago.json: #{e.message}"
            end
        end
        cfg
    end

    def ap_write_connect_config(cfg)
        path = ap_config_path
        existing = {}
        if File.exist?(path)
            begin
                existing = ap_read_json_file(path)
            rescue StandardError
                existing = {}
            end
        end
        %w[hostname port name password].each { |key| existing[key] = cfg[key].to_s }
        File.write(path, JSON.pretty_generate(existing))
        true
    rescue StandardError => e
        puts "[Archipelago_Combined] Couldn't write archipelago.json: #{e.message}"
        false
    end

    def ap_normalize_server(host, port)
        h = host.to_s.strip.sub(/\A[a-z]+:\/\//i, "").sub(/\/+\z/, "")
        p = port.to_s.strip
        if h =~ /\A(.+):(\d+)\z/
            h = $1
            p = $2
        end
        [h, p]
    end

    module Archipelago
        class Client
            module BS2Diagnostics
                def connect_thread
                    @bs2_connect_thread
                end

                def connection_refused_errors
                    @bs2_refused_errors
                end

                def connect
                    @bs2_refused_errors = nil
                    before = Thread.list
                    super
                    started = Thread.list - before
                    @bs2_connect_thread = started.first unless started.empty?
                end

                private

                def add_default_listeners
                    super
                    @listeners["ConnectionRefused"].clear
                    add_listener("ConnectionRefused") do |msg|
                        @bs2_refused_errors = Array(msg["errors"]).map(&:to_s)
                        @bs2_refused_errors = ["unknown"] if @bs2_refused_errors.empty?
                        puts "[Archipelago] Connection refused: #{@bs2_refused_errors.join(', ')}"
                    end
                end
            end
            prepend BS2Diagnostics
        end
    end

    class Window_APConnectList < Window_Selectable
        LABELS     = ["Server", "Port", "Slot name", "Password", "Test connection", "Save and go back"]
        FIELD_KEYS = %w[hostname port name password]
        attr_reader :values
        attr_accessor :edit_index, :edit_buffer

        def initialize(x, y, width, values)
            super(x, y, width, fitting_height(LABELS.size))
            @values = values
            @edit_index = nil
            @edit_buffer = ""
            refresh
            select(0)
            activate
        end

        def item_max
            LABELS.size
        end

        def display_value(index)
            if index == @edit_index
                @edit_buffer + "_"
            elsif index == 3
                pw = @values["password"].to_s
                pw.empty? ? "(none)" : "*" * pw.size
            else
                v = @values[FIELD_KEYS[index]].to_s
                v.empty? ? "(not set)" : v
            end
        end

        def draw_item(index)
            rect = item_rect_for_text(index)
            if index < FIELD_KEYS.size
                change_color(system_color)
                draw_text(rect.x, rect.y, 110, line_height, LABELS[index])
                change_color(normal_color)
                draw_text(rect.x + 120, rect.y, rect.width - 120, line_height, display_value(index))
            else
                change_color(normal_color)
                draw_text(rect, LABELS[index], 1)
            end
        end
    end

    class Window_APStatus < Window_Base
        def set_status(text, tone = :normal)
            contents.clear
            change_color(tone == :good ? power_up_color : (tone == :bad ? power_down_color : normal_color))
            max_lines = [contents_height / line_height, 1].max
            wrap(text.to_s, contents_width).first(max_lines).each_with_index do |line, i|
                draw_text(0, i * line_height, contents_width, line_height, line)
            end
            change_color(normal_color)
        end

        def wrap(text, max_width)
            lines = []
            line = ""
            text.split(" ").each do |word|
                trial = line.empty? ? word : "#{line} #{word}"
                if !line.empty? && text_size(trial).width > max_width
                    lines << line
                    line = word
                else
                    line = trial
                end
            end
            lines << line unless line.empty?
            lines
        end
    end

    class Scene_APConnect < Scene_Base
        def start
            super
            create_background
            @values = $ap_form_connect ? $ap_form_connect.dup : ap_read_connect_config
            @header = Window_Help.new(1)
            @header.set_text("Archipelago Connection")
            @list = Window_APConnectList.new(0, @header.height, Graphics.width, @values)
            @list.set_handler(:ok,     method(:on_list_ok))
            @list.set_handler(:cancel, method(:leave))
            top = @list.y + @list.height
            @status = Window_APStatus.new(0, top, Graphics.width, [Graphics.height - top, 72].max)
            @mode = :menu
            show_status("Pick a field and press Enter to edit it. Esc goes back without saving.")
            if $ap_connect_notice
                show_status("Can't start the game yet: #{$ap_connect_notice} Fix it here, save, then choose New Game again.", :bad)
                $ap_connect_notice = nil
            end
        end

        def create_background
            @background_sprite = Sprite.new
            @background_sprite.bitmap = SceneManager.background_bitmap
            @background_sprite.color.set(16, 16, 16, 128)
        end

        def terminate
            super
            Input.text_input = false
            @background_sprite.dispose if @background_sprite
        end

        def update
            super
            case @mode
            when :editing then update_edit
            when :testing then update_test
            end
        end

        def show_status(text, tone = :normal)
            @status.set_status(text, tone)
        end

        #----------------------------------------------------------------------
        # Menu
        #----------------------------------------------------------------------
        def on_list_ok
            idx = @list.index
            if idx < Window_APConnectList::FIELD_KEYS.size
                begin_edit(idx)
            elsif idx == 4
                begin_test
            else
                save_and_leave
            end
        end

        def leave
            $ap_returning_from_connect_form = true
            SceneManager.return
        end

        #----------------------------------------------------------------------
        #----------------------------------------------------------------------
        def ap_key?(name)
            Input.triggerex?(name)
        rescue StandardError
            false
        end

        def begin_edit(idx)
            @mode = :editing
            @edit_idx = idx
            key = Window_APConnectList::FIELD_KEYS[idx]
            @list.edit_index = idx
            @list.edit_buffer = @values[key].to_s.dup
            Input.text_input = true
            Input.gets # drop anything typed before now
            @list.redraw_item(idx)
            show_status("Type the value. Enter confirms, Esc cancels, Ctrl+V pastes, Delete clears the field.")
        end

        def update_edit
            buf = @list.edit_buffer
            if Input.triggerex?(:RETURN)
                return finish_edit(true)
            elsif ap_key?(:ESCAPE)
                return finish_edit(false)
            end
            if ap_key?(:DELETE)
                buf.clear
            elsif Input.pressex?(:LCTRL) || Input.pressex?(:RCTRL)
                if Input.triggerex?(:V)
                    buf << Input.clipboard.to_s.gsub(/[\r\n\t]/, "")
                elsif Input.triggerex?(:C)
                    Input.clipboard = buf
                end
            elsif Input.triggerex?(:BACKSPACE) || Input.timeex?(:BACKSPACE) >= 0.75
                buf.chop!
            else
                got = Input.gets
                buf << got.gsub(/[\r\n\t]/, "") unless got.nil? || got.empty?
            end
            @list.redraw_item(@edit_idx)
        end

        def finish_edit(commit)
            idx = @edit_idx
            key = Window_APConnectList::FIELD_KEYS[idx]
            message = nil
            tone = :normal
            if commit
                val = @list.edit_buffer.dup
                val = val.strip unless key == "password"
                case key
                when "hostname"
                    host, port = ap_normalize_server(val, @values["port"])
                    @values["hostname"] = host
                    @values["port"] = port
                when "port"
                    if val.empty? || (val =~ /\A\d+\z/ && (1..65535).cover?(val.to_i))
                        @values["port"] = val
                    else
                        message = "Port must be a number from 1 to 65535 - kept the old value."
                        tone = :bad
                    end
                else
                    @values[key] = val
                end
            end
            Input.text_input = false
            @list.edit_index = nil
            @list.refresh
            @mode = :menu
            @list.activate
            show_status(message || "Pick a field and press Enter to edit it. Esc goes back without saving.", tone)
        end

        #----------------------------------------------------------------------
        #----------------------------------------------------------------------
        def validation_error
            host, port = ap_normalize_server(@values["hostname"], @values["port"])
            return "The server address is empty." if host.empty?
            return "The port must be a number from 1 to 65535." unless port =~ /\A\d+\z/ && (1..65535).cover?(port.to_i)
            return "The slot name is empty." if @values["name"].to_s.strip.empty?
            nil
        end

        def normalize_values!
            host, port = ap_normalize_server(@values["hostname"], @values["port"])
            @values["hostname"] = host
            @values["port"] = port
        end

        def save_values
            normalize_values!
            $ap_form_connect = @values.dup
            ap_write_connect_config(@values)
        end

        def save_and_leave
            err = validation_error
            if err
                show_status(err, :bad)
                @list.activate
                return
            end
            if save_values
                leave
            else
                show_status("Couldn't write archipelago.json (is the game folder read-only?). " \
                            "Your values will still be used until you close the game. Press Esc to go back.", :bad)
                @list.refresh
                @list.activate
            end
        end

        #----------------------------------------------------------------------
        #----------------------------------------------------------------------
        def begin_test
            err = validation_error
            if err
                show_status(err, :bad)
                @list.activate
                return
            end
            normalize_values!
            @list.refresh
            ci = $archipelago.connect_info
            ci["hostname"] = @values["hostname"]
            ci["port"] = @values["port"].to_i
            ci["name"] = @values["name"].to_s
            ci["password"] = @values["password"].to_s
            @test_started = Time.now
            @test_last_shown = -1
            @mode = :testing
            $archipelago.connect
        end

        def update_test
            client = $archipelago
            target = "#{@values['hostname']}:#{@values['port']}"
            thread = client.connect_thread
            if client.client_connect_status == Archipelago::ConnectStatus::CONNECTED
                saved = save_values
                finish_test(:good, "Connected to #{target} as '#{@values['name']}'. " +
                    (saved ? "Settings saved." : "(Couldn't write archipelago.json, but the values will be used this session.)"))
            elsif (refused = client.connection_refused_errors)
                finish_test(:bad, describe_refusal(refused))
            elsif @values["password"].to_s.empty? && server_wants_password?(client)
                finish_test(:bad, "This room is password protected. Enter the password and test again.")
            elsif thread && !thread.alive?
                finish_test(:bad, describe_error(thread_error(thread), target))
            elsif Time.now - @test_started > AP_CONNECT_TEST_TIMEOUT
                finish_test(:bad, "No response from #{target} after #{AP_CONNECT_TEST_TIMEOUT} seconds.")
            elsif Input.trigger?(:B)
                finish_test(:normal, "Cancelled.")
            else
                secs = (Time.now - @test_started).to_i
                if secs != @test_last_shown
                    @test_last_shown = secs
                    show_status("Connecting to #{target}... (#{secs}s) Esc cancels.")
                end
            end
        end

        def server_wants_password?(client)
            client.data.game_data["password"] ? true : false
        rescue StandardError
            false
        end

        def thread_error(thread)
            thread.value
            nil
        rescue StandardError => e
            e
        end

        def describe_refusal(errors)
            parts = errors.map do |code|
                case code
                when "InvalidSlot"           then "the server has no slot named '#{@values['name']}' (slot names are case-sensitive)"
                when "InvalidPassword"       then "wrong password"
                when "InvalidGame"           then "that slot isn't a Black Souls II slot"
                when "IncompatibleVersion"   then "client/server version mismatch"
                when "InvalidItemsHandling"  then "item handling mode rejected by the server"
                else code
                end
            end
            "The server refused the connection: #{parts.join('; ')}."
        end

        def describe_error(error, target)
            case error
            when nil
                "The connection closed before the server answered."
            when Errno::ECONNREFUSED
                "#{target} refused the connection. Check the port number and that the room is running."
            when Errno::ETIMEDOUT, Errno::EHOSTUNREACH, Errno::ENETUNREACH
                "Couldn't reach #{target} (timed out)."
            else
                if defined?(::SocketError) && error.is_a?(::SocketError)
                    "Couldn't find the server '#{@values['hostname']}'. Check the spelling and your internet connection."
                else
                    "Couldn't connect: #{error.class}: #{error.message}"[0, 160]
                end
            end
        end

        def finish_test(tone, message)
            begin
                $archipelago.disconnect
            rescue StandardError
            end
            begin
                restart_archipelago
            rescue StandardError => e
                puts "[Archipelago_Combined] restart after test failed: #{e.message}"
            end
            @mode = :menu
            @list.activate
            show_status(message, tone)
        end
    end

    module BS2_TitleCommandAPConnect
        def make_command_list
            add_command(Vocab::new_game, :new_game)
            add_command(Vocab::continue, :continue, continue_enabled)
            add_command($ap_title_vanilla ? "Randomizer: Off" : "Randomizer: On", :ap_mode)
            add_command("Archipelago", :ap_connect, !$ap_title_vanilla)
            add_command(Vocab::shutdown, :shutdown)
        end
    end
    Window_TitleCommand.prepend(BS2_TitleCommandAPConnect)

    module BS2_TitleSceneAPConnect
        def create_command_window
            super
            @command_window.set_handler(:ap_connect, method(:command_ap_connect))
            @command_window.set_handler(:ap_mode, method(:command_ap_mode))
        end

        def post_start
            super
            SceneManager.call(Scene_APConnect) if $ap_connect_notice
        end

        def command_ap_mode
            $ap_title_vanilla = !$ap_title_vanilla
            @command_window.refresh
            @command_window.activate
        end

        def command_ap_connect
            close_command_window
            SceneManager.call(Scene_APConnect)
        end
    end
    Scene_Title.prepend(BS2_TitleSceneAPConnect)

#==============================================================================
#==============================================================================
module BS2Randomizer
    CONFIG_FILE = "RandomizerConfig.txt"
    DEFAULTS = {
        "seed" => "12345",
        "enemy_randomization" => "true",
        "room_transition_randomization" => "false",
        "regional_transition_randomization" => "false",
        "regional_randomization" => "false",
        "shop_item_randomization" => "false",
        "non_ap_item_randomization" => "true"
    }

    INTRO_MAP_IDS = [185, 7, 110]
    NEVER_SHUFFLE_ITEM_IDS = [69, 70, 95]


    BLOODY_KEY_ITEM_ID = 68
    CRASH_CHAMBER_MAP_ID = 1

    MAP_REGION_IDS = {1=>51,2=>2,3=>1003,4=>1003,5=>2,6=>1003,7=>7,8=>8,9=>9,10=>28,11=>11,12=>12,13=>11,14=>11,15=>11,16=>37,17=>9,18=>38,19=>81,20=>12,21=>12,22=>12,23=>9,24=>24,25=>25,26=>26,27=>26,28=>28,29=>29,30=>30,31=>31,32=>31,33=>34,34=>34,35=>35,36=>36,37=>37,38=>38,39=>39,40=>39,41=>41,42=>81,43=>24,44=>45,45=>45,46=>46,47=>47,48=>48,49=>49,50=>12,51=>51,52=>51,53=>51,54=>51,55=>51,56=>2,57=>46,58=>58,59=>1003,60=>46,61=>34,62=>34,63=>37,64=>37,65=>37,66=>12,67=>12,68=>12,69=>12,70=>12,71=>38,72=>38,73=>38,74=>38,75=>41,76=>41,77=>41,78=>41,79=>41,80=>41,81=>81,82=>81,83=>81,84=>81,85=>12,86=>25,87=>38,88=>38,89=>38,90=>38,91=>25,92=>25,93=>25,94=>25,95=>30,96=>30,97=>7,98=>7,99=>7,100=>101,101=>101,102=>30,103=>30,104=>35,105=>30,106=>30,107=>31,108=>31,109=>31,110=>7,111=>31,112=>11,113=>26,114=>11,115=>81,116=>81,117=>28,118=>28,119=>28,120=>28,121=>7,122=>28,123=>28,124=>28,125=>28,126=>47,127=>47,128=>47,129=>47,130=>1003,131=>2,132=>51,133=>47,134=>36,135=>36,136=>51,137=>36,138=>36,139=>139,140=>28,141=>139,142=>36,143=>36,144=>36,145=>36,146=>31,147=>36,148=>36,149=>9,150=>9,151=>8,152=>101,153=>8,154=>9,155=>9,156=>156,157=>24,158=>24,159=>24,160=>24,161=>45,162=>45,163=>45,164=>45,165=>46,166=>2,167=>46,168=>46,169=>46,170=>46,171=>48,172=>48,173=>46,174=>46,175=>48,176=>12,177=>46,178=>49,179=>49,180=>31,181=>101,182=>47,183=>36,184=>34,185=>7,186=>7,187=>7,188=>7,189=>7,190=>7,191=>7,192=>7,193=>49,194=>49,195=>7,196=>139,197=>139,198=>101,199=>11,200=>41,201=>26,202=>202,203=>202,204=>202,205=>202,206=>202,207=>202,208=>202,209=>202,210=>202,211=>202,212=>202,213=>202,214=>202,215=>101,216=>202,217=>202,218=>202,219=>202,220=>202,221=>202,222=>202,223=>202,224=>202,225=>202,226=>202,227=>202,228=>202,229=>202,230=>202,231=>202,232=>202,233=>202,234=>202,235=>202,236=>202,237=>202,238=>202,239=>202,240=>202,241=>202,242=>202,243=>202,244=>202,245=>202,246=>202,247=>202,248=>202,249=>202,250=>202,251=>202,252=>26,253=>202,254=>202,255=>202,256=>202,257=>202,258=>202,259=>202,260=>46,261=>31,262=>202,263=>202,264=>202,265=>202,266=>202,267=>202,268=>202,269=>202,270=>202,271=>202,272=>202,273=>49,274=>46,275=>46,276=>46,277=>46,278=>202,279=>46,280=>202,281=>202,282=>202,283=>202,284=>202,285=>202,286=>202,287=>202,288=>202,289=>202,290=>202,291=>202,292=>202,293=>202,294=>202,295=>202,296=>202,297=>202,298=>202,299=>202,300=>202,301=>202,302=>202,303=>202,304=>31,305=>202,306=>202,307=>202,308=>202,309=>202,310=>310,311=>47,312=>310,313=>310,314=>310,315=>202,316=>310,317=>310,318=>310,319=>310,320=>310,321=>310,322=>310,323=>310,324=>310,325=>310,326=>310,327=>310,328=>310,329=>310,330=>310,331=>331,332=>331,333=>331,334=>331,335=>331,336=>331,337=>331,338=>331,339=>331,340=>331,341=>331,342=>331,343=>331,344=>331,345=>331,346=>331,347=>331,348=>331,349=>331,350=>331,351=>331,352=>331,353=>331,354=>331,355=>331,356=>331,357=>331,358=>310,359=>331,360=>331,361=>331,362=>331,363=>331,364=>331,365=>331,366=>331,367=>331,368=>331,369=>331,370=>331,371=>331,372=>331,373=>331,374=>331,375=>331,376=>331,377=>331,378=>331,379=>331,380=>331,381=>331,382=>331,383=>331,384=>331,385=>331,386=>331,387=>331,388=>7,389=>7,390=>7,391=>7,392=>331,393=>331,394=>331,395=>331,396=>331,397=>202,398=>331,399=>331,400=>331,401=>331,402=>331,403=>202,404=>202,405=>202,406=>202,407=>202,408=>202,409=>331,410=>331}

    def self.config
        return @config if @config
        @config = DEFAULTS.clone
        if File.exist?(CONFIG_FILE)
            File.readlines(CONFIG_FILE).each do |line|
                line = line.strip
                next if line.empty? || line[0,1] == "#" || !line.include?("=")
                key, value = line.split("=", 2)
                @config[key.strip.downcase] = value.strip
            end
        end
        @config
    end

    def self.enabled?(key)
        v = config[key].to_s.downcase
        v == "true" || v == "1" || v == "yes" || v == "on"
    end

    def self.seed
        config["seed"].to_i
    end

    def self.hash_value(text)
        h = seed & 0x7fffffff
        text.to_s.each_byte { |b| h = ((h * 1103515245) + b + 12345) & 0x7fffffff }
        h
    end

    def self.pick(pool, key)
        return nil if pool.nil? || pool.empty?
        pool[hash_value(key) % pool.length]
    end

    def self.region_for_map(map_id)
        MAP_REGION_IDS[map_id.to_i] || map_id.to_i
    end

    def self.regional_mode?
        enabled?("regional_randomization") || enabled?("regional_transition_randomization")
    end

    def self.never_shuffle_item?(id)
        NEVER_SHUFFLE_ITEM_IDS.include?(id.to_i)
    end

    def self.protected_bloody_key?(interpreter, params)
        map_id(interpreter) == CRASH_CHAMBER_MAP_ID && params && params[0].to_i == BLOODY_KEY_ITEM_ID
    end

    def self.map_id(interpreter)
        interpreter.instance_variable_get(:@map_id).to_i
    end

    def self.intro_map?(interpreter)
        INTRO_MAP_IDS.include?(map_id(interpreter))
    end

    def self.transfer_key(interpreter, params)
        map_id   = interpreter.instance_variable_get(:@map_id).to_i
        event_id = interpreter.instance_variable_get(:@event_id).to_i
        index    = interpreter.instance_variable_get(:@index).to_i
        [map_id, event_id, index, params[1].to_i, params[2].to_i, params[3].to_i].join(":")
    end

    KIND_LABELS = { "item" => "Item", "weapon" => "Weapon", "armor" => "Armor" }

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    REGION_ITEM_POOLS = {2=>[1, 3, 4, 5, 6, 10, 11, 12, 13, 18, 20, 22, 23, 26, 30, 31, 33, 35, 36, 37, 38, 39, 40, 47, 48, 49, 50, 53, 60, 61, 63, 64, 77, 90, 214, 336, 364],7=>[1, 2, 3, 4, 5, 6, 7, 18, 30, 49, 63, 67],8=>[8, 9, 10, 14, 23, 28, 30, 34, 42, 44, 47, 50, 53, 54, 57, 59, 63, 223, 362],9=>[2, 6, 8, 10, 11, 13, 14, 16, 22, 23, 28, 34, 41, 43, 49, 60, 62, 63, 79, 103, 207, 326, 332, 350],11=>[6, 12, 13, 14, 19, 20, 33, 35, 45, 46, 49, 51, 56, 57, 58, 61, 71, 77, 78, 79, 85, 94],12=>[1, 2, 3, 6, 7, 10, 14, 15, 18, 19, 22, 23, 27, 28, 38, 40, 42, 48, 49, 51, 54, 57, 62, 63, 98, 205, 213, 341],24=>[6, 13, 14, 15, 19, 24, 29, 44, 49, 59, 88, 102, 208, 211, 292],25=>[1, 6, 9, 10, 11, 12, 13, 14, 18, 22, 23, 26, 27, 28, 32, 33, 38, 39, 40, 42, 49, 50, 51, 53, 54, 56, 63, 94, 203, 212, 320],26=>[2, 7, 9, 10, 12, 17, 18, 19, 21, 25, 60, 78, 92],28=>[6, 9, 10, 12, 13, 15, 20, 22, 23, 25, 27, 28, 29, 33, 34, 40, 41, 42, 43, 44, 47, 49, 56, 61, 94],29=>[9, 17, 20, 23, 27, 28, 29],30=>[3, 6, 8, 11, 20, 23, 26, 27, 28, 31, 37, 42, 49, 51, 52, 56, 58, 63, 90, 204],31=>[1, 7, 8, 9, 10, 13, 15, 17, 18, 21, 23, 24, 25, 28, 31, 41, 42, 46, 49, 56, 57, 58, 59, 61, 62, 63, 72, 89, 91, 94, 97, 101, 104, 105, 106, 206, 215, 216, 219, 293, 339, 343],34=>[1, 2, 4, 5, 6, 9, 10, 14, 16, 18, 21, 22, 23, 25, 26, 27, 34, 35, 38, 39, 48, 49, 54, 65, 74, 81, 83, 191, 199, 322],35=>[1, 3, 5, 9, 11, 12, 15, 16, 23, 24, 25, 26, 27, 28, 33, 39, 49, 52, 59, 64, 321],36=>[1, 3, 5, 7, 9, 10, 11, 12, 13, 14, 15, 16, 18, 19, 20, 21, 23, 25, 27, 28, 30, 31, 34, 40, 41, 46, 47, 49, 53, 59, 64, 210, 335, 338, 360],37=>[1, 3, 5, 8, 11, 14, 18, 19, 21, 23, 25, 26, 27, 32, 37, 38, 39, 40, 41, 47, 49, 63, 76, 221, 224, 349],38=>[1, 6, 7, 9, 11, 13, 20, 23, 27, 28, 40, 47, 49, 52, 54, 59, 63, 64, 209, 331, 355],39=>[2, 4, 9, 10, 11, 12, 13, 14, 20, 21, 22, 24, 26, 27, 28, 52, 61, 344],41=>[1, 2, 11, 13, 14, 16, 18, 20, 21, 23, 24, 27, 28, 29, 31, 40, 41, 42, 47, 49, 58, 65, 73, 76, 90],45=>[1, 2, 6, 7, 9, 10, 11, 12, 13, 15, 16, 17, 18, 19, 23, 24, 25, 28, 32, 34, 39, 42, 43, 44, 45, 52, 54, 57, 58, 59, 64, 73, 76, 77, 79, 217, 361],46=>[1, 9, 10, 11, 12, 13, 15, 16, 23, 24, 25, 29, 45, 47, 49, 56, 59, 63, 64, 71, 78, 79, 80, 82, 89, 94, 180, 181, 182, 183, 222, 225],47=>[3, 5, 6, 9, 11, 13, 18, 23, 24, 28, 30, 31, 32, 33, 40, 42, 50, 53, 56, 201, 218, 220, 291, 354],49=>[9, 10, 11, 12, 13, 14, 15, 16, 330],51=>[3, 5, 9, 11, 15, 17, 18, 20, 23, 26, 30, 32, 35, 36, 37, 46, 47, 49, 53, 56, 68, 71, 88, 219, 357],58=>[197],81=>[1, 2, 7, 8, 9, 10, 11, 12, 13, 14, 15, 18, 20, 21, 22, 23, 25, 26, 27, 28, 32, 33, 34, 35, 37, 40, 42, 46, 49, 50, 52, 53, 54, 58, 60, 64, 77, 202],101=>[1, 2, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 19, 23, 25, 29, 49, 56, 57, 63, 71, 80, 88, 194, 215, 291, 292, 293, 327, 328, 329, 333, 340, 341, 345, 352, 353, 356, 358, 376, 377],139=>[6, 8, 11, 12, 15, 17, 18, 28, 44, 61, 64, 71, 79, 85, 86, 94, 226, 342],156=>[10, 14, 24],202=>[9, 10, 11, 12, 13, 14, 15, 16, 17, 24, 59, 60, 79, 84, 95, 96],310=>[3, 6, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 25, 31, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 49, 52, 54, 56, 60, 62, 64, 79, 84, 85, 86, 89, 94, 98, 99, 100, 101, 103, 108, 190, 191, 227, 298, 363, 367, 368],331=>[1, 2, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 23, 25, 26, 27, 28, 29, 32, 34, 35, 43, 45, 46, 49, 50, 51, 56, 60, 76, 77, 79, 80, 84, 86, 94, 97, 101, 102, 104, 105, 106, 107, 108, 229, 230, 231, 232, 300, 301, 303, 365, 366, 376, 377],1003=>[4, 9, 12, 13, 14, 16, 18, 21, 23, 25, 26, 37, 38, 40, 46, 47, 57, 59, 61, 62, 63, 71]}
    REGION_WEAPON_POOLS = {2=>[222],8=>[104],9=>[391],11=>[299],12=>[167, 361, 373],26=>[421, 457],28=>[379],29=>[101, 122, 133, 144, 155, 166, 188, 221, 232, 282, 323],30=>[145],34=>[112, 200],36=>[355],37=>[156],39=>[178, 211],41=>[101, 266],45=>[311, 385],47=>[277, 311],51=>[255, 397],81=>[244],101=>[134, 288, 310, 403, 409, 415, 433, 451, 469, 476, 482],139=>[309],310=>[463],1003=>[233]}
    REGION_ARMOR_POOLS = {2=>[5, 6, 7, 31, 42, 65, 80, 81, 82],7=>[152],8=>[28, 34, 133, 134],9=>[56, 111, 116, 129],11=>[71, 72, 73],12=>[11, 86, 120, 124],24=>[12, 107, 138],25=>[18, 75, 121, 122],26=>[54, 122],28=>[58, 84, 114, 142],30=>[20, 30, 83, 117, 127],31=>[118, 169],34=>[14, 16, 22, 24, 46, 52, 66, 76, 79, 89, 99, 101],35=>[21, 48, 228],36=>[3, 19, 27, 35, 39, 59],37=>[15, 23, 26, 40, 47, 91, 104, 140],38=>[44, 84, 98],41=>[1, 2, 17, 25, 51, 153],45=>[4, 29, 36, 55, 85, 125, 135, 139, 158],46=>[61, 63, 131, 152],47=>[13, 57, 83, 128],49=>[100],51=>[43, 77, 79],81=>[32, 41, 94, 109],101=>[49, 50, 54, 67, 82, 86, 87, 88, 100, 113, 123, 125, 129, 137, 143, 144, 145, 146, 147, 148, 154, 155, 156, 216, 230, 231, 236, 242],139=>[62, 149],202=>[220],310=>[161, 183, 195, 214, 215, 219, 221, 222, 238],331=>[37, 147, 164, 179, 186, 189, 192, 198, 213, 218, 225, 226, 227, 229, 230, 231, 232, 233, 234, 235, 239, 241],1003=>[45, 93, 101]}

    def self.region_pool(kind, map_id)
        region = region_for_map(map_id)
        case kind.to_s
        when "item"   then REGION_ITEM_POOLS[region] || []
        when "weapon" then REGION_WEAPON_POOLS[region] || []
        when "armor"  then REGION_ARMOR_POOLS[region] || []
        else []
        end
    end

    def self.display_name(kind, id)
        case kind.to_s
        when "item"   then $data_items[id] && $data_items[id].name
        when "weapon" then $data_weapons[id] && $data_weapons[id].name
        when "armor"  then $data_armors[id] && $data_armors[id].name
        end
    end

    def self.in_endless_floor?
        defined?($game_switches) && $game_switches && ($game_switches[675] || $game_switches[676])
    end

    def self.excluded_by_name?(kind, id)
        name = display_name(kind, id)
        return false unless name
        defined?($ap_excluded_item_names) && $ap_excluded_item_names.include?(name)
    end


    def self.normalize_item_name(name)
        name.to_s.downcase.gsub(/\bthe\b/, "").gsub(/[^a-z0-9]/, "")
    end

    def self.normalized_pool_keys
        return @normalized_pool_keys if @normalized_pool_keys
        seen = {}
        ambiguous = {}
        ap_location_pool.each_key do |key|
            norm = normalize_item_name(key)
            ambiguous[norm] = true if seen.key?(norm)
            seen[norm] = key
        end
        ambiguous.each_key { |norm| seen.delete(norm) }
        @normalized_pool_keys = seen
    end

    def self.pool_key_for(name)
        return name if ap_location_pool.key?(name)
        return name if MULTI_LOCATION_ITEM_DISAMBIGUATION.key?(name)
        normalized_pool_keys[normalize_item_name(name)] || name
    end

    def self.has_ap_location?(kind, id)
        return false if excluded_by_name?(kind, id)
        name = display_name(kind, id)
        return false unless name
        candidates = ap_location_pool[pool_key_for(name)]
        candidates && !candidates.empty?
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    def self.non_ap_region_pool(kind, map_id)
        region_pool(kind, map_id).select do |id|
            !has_ap_location?(kind, id) && !excluded_by_name?(kind, id)
        end
    end

    def self.shuffled_non_ap_item_id(kind, map_id, original_id)
        return original_id unless enabled?("non_ap_item_randomization")
        ids = non_ap_region_pool(kind, map_id)
        return original_id unless ids.include?(original_id.to_i)
        cache_key = "nonap:" + region_for_map(map_id).to_s + ":" + kind.to_s
        permutation_for_ids(ids, cache_key)[original_id.to_i] || original_id
    end

    def self.build_ap_randomized_items!
        $ap_randomized_items = {}
       
        [[$data_items, "items", "item"], [$data_weapons, "weapons", "weapon"], [$data_armors, "armors", "armor"]].each do |data, plural, kind|
            next unless data
            data.each_with_index do |obj, id|
                next if id == 0 || obj.nil?
                $ap_randomized_items[[plural, id]] = true if has_ap_location?(kind, id)
            end
        end
        $ap_randomized_items
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    AP_LOCATION_POOL_FILE = "ap_location_pool.json"

    def self.ap_location_pool
        return @ap_location_pool if @ap_location_pool
        @ap_location_pool = {}
        if File.exist?(AP_LOCATION_POOL_FILE)
            @ap_location_pool = JSON.parse(File.read(AP_LOCATION_POOL_FILE))
        else
            puts "[Archipelago_Combined] WARNING: #{AP_LOCATION_POOL_FILE} not found next to the game exe -- AP location checks will not work. Copy the file there."
        end
        @ap_location_pool
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    MULTI_LOCATION_ITEM_DISAMBIGUATION = {
        "Flame Stoneplate Ring" => {96 => "SH: Flame Stoneplate Ring", 126 => "FF: Flame Stoneplate Ring"},
        "Poisonbite Ring" => {42 => "IF: Poisonbite Ring", 62 => "RGC: Poisonbite Ring"},
        "Ring of White Crow" => {93 => "BFM: Ring of White Crow", 26 => "BoG: Ring of White Crow"},
        "Sorcerer's Staff" => {70 => "MW: Sorcerer's Staff", 34 => "RGC: Sorcerer's Staff"},
        "Thunder Stoneplate Ring" => {71 => "SF: Thunder Stoneplate Ring", 118 => "ORS: Thunder Stoneplate Ring"},
        "Ring of Heaven" => {9 => "OWU: Ring of Heaven", 101 => "LD: Ring of Heaven (exchange for Soul of the Bright Star)"},
        "Spell Stoneplate Ring" => {66 => "MW: Spell Stoneplate Ring", 101 => "LD: Spell Stoneplate Ring (exchange for Soul of the Pregnant Cake)"},
        "Ring of Steel Protection" => {131 => "LT: Ring of Steel Protection", 101 => "LD: Ring of Steel Protection (exchange for Soul of the Gray Eagle)"},
    }

    $ap_item_occurrence_counters = Hash.new(0)

    AP_GRANT_LOCATION_OVERRIDES = {
        ["item", 141, 226] => "DS: Fairy Tale [Pinocchio]",
        ["armor", 408, 220] => "CD: Mystery of Night Sky (Ashes Reignited)",
    }

    def self.ap_location_name(kind, map_id, original_id)
        override = AP_GRANT_LOCATION_OVERRIDES[[kind.to_s, map_id.to_i, original_id.to_i]]
        return override if override

        display_name = case kind.to_s
                        when "item"   then $data_items[original_id] && $data_items[original_id].name
                        when "weapon" then $data_weapons[original_id] && $data_weapons[original_id].name
                        when "armor"  then $data_armors[original_id] && $data_armors[original_id].name
                        end
        return nil unless display_name

        display_name = pool_key_for(display_name)
        disambiguation = MULTI_LOCATION_ITEM_DISAMBIGUATION[display_name]
        if disambiguation
            matched = disambiguation[map_id.to_i]
            return matched if matched
            puts "[Archipelago_Combined] WARNING: '#{display_name}' granted from map #{map_id}, which isn't in its disambiguation table -- falling back to occurrence-count guessing, this pickup's check may be wrong."
        end

        candidates = ap_location_pool[display_name]
        return nil if candidates.nil? || candidates.empty?

        key = [kind.to_s, original_id]
        idx = $ap_item_occurrence_counters[key]
        $ap_item_occurrence_counters[key] += 1
        if idx >= candidates.length
            puts "[Archipelago_Combined] WARNING: saw '#{display_name}' (#{kind}) #{idx + 1} times, but only #{candidates.length} location(s) exist for it in the pool. Wrapping around -- this pickup's check may be wrong."
            idx = idx % candidates.length
        end
        candidates[idx]
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    REGION_TROOP_POOLS = {2=>[4, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 32, 33, 34, 176, 286, 287, 288, 369, 629],8=>[31, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 183, 229],9=>[141, 142, 143, 184, 185, 240, 243, 244, 245, 246, 247, 248, 249, 289, 290],11=>[331, 334, 335, 336, 337, 338, 339, 346, 347, 348, 369],12=>[141, 142, 143, 144, 145, 146, 147, 148, 149, 150, 151, 152, 181, 199, 200, 366],24=>[187, 218, 219],25=>[96, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 117, 128, 179, 223, 227, 228, 239, 289, 290],26=>[116, 208, 209, 211, 289, 290, 332, 333, 371],28=>[154, 155, 156, 157, 158, 159, 239, 343, 356, 357, 360, 361],29=>[177],30=>[28, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127, 180, 271, 367, 369, 370],31=>[133, 134, 135, 136, 137, 138, 139, 182, 201, 220, 221, 230, 368, 369, 591],34=>[15, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 90, 188, 189, 237, 270, 273, 364, 369],35=>[202, 210, 238, 251, 252, 253, 254, 255, 256, 258, 369],36=>[90, 186, 203, 204, 208, 209, 215, 254, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 289, 290, 369],37=>[62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 190, 191, 222, 225, 237, 369],38=>[15, 73, 74, 75, 76, 77, 78, 79, 80, 192, 193, 194, 238, 289, 290, 369],39=>[76, 80, 81, 195],41=>[83, 84, 85, 86, 87, 88, 89, 90, 91, 196, 197, 238],45=>[168, 169, 212, 213, 231, 241, 274, 275, 276, 277, 278, 279, 280, 281, 282, 283, 284, 285, 291],46=>[141, 142, 143, 163, 209, 214, 233, 289, 290, 293, 294, 295, 296, 297, 298, 299, 300, 301, 302, 303, 304, 305, 306, 308],47=>[129, 130, 131, 216, 217, 232, 239, 369, 523],48=>[309, 310, 311, 312],49=>[313, 314, 315, 316, 317, 318, 319, 320, 321, 322, 323, 324, 325, 326, 327, 328, 358, 372, 373],51=>[1, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 14, 173, 174, 223, 286, 287, 288, 363],58=>[175],81=>[15, 36, 90, 93, 94, 95, 96, 97, 98, 99, 100, 101, 178, 198, 272],101=>[226],139=>[332, 337, 341, 342, 344, 349, 350, 351, 352, 353, 354],156=>[205, 206, 207],202=>[500, 501, 538, 539, 622, 623, 624, 625, 626, 627],310=>[542, 546, 549, 550, 551, 552, 553, 554, 555, 556, 557, 558, 559, 560, 561, 562, 563, 564, 566, 567, 568, 569, 600],331=>[90, 544, 571, 572, 573, 574, 575, 576, 577, 578, 579, 580, 581, 582, 583, 584, 585, 586, 587, 588, 589, 590, 591, 592, 593, 594, 601, 603, 604, 606, 608, 609, 610, 611, 613, 614, 615, 616, 617, 620],1003=>[16, 17, 19, 25, 35, 208, 209, 237, 286, 287, 288, 289, 290]}

    def self.troop_pool
        return @troop_pool if @troop_pool
        @troop_pool = []
        if $data_troops
            $data_troops.each_with_index do |troop, id|
                next if id == 0 || troop.nil?
                members = troop.respond_to?(:members) ? troop.members : []
                next if members.nil? || members.empty?
                @troop_pool << id
            end
        end
        @troop_pool
    end

    def self.permutation_for_ids(ids, cache_key)
        @permutation_maps ||= {}
        return @permutation_maps[cache_key] if @permutation_maps[cache_key]
        ids = ids.uniq.clone
        result = {}
        if ids.length == 1
            result[ids[0]] = ids[0]
        elsif ids.length > 1
            shuffled = ids.clone
            state = hash_value("perm:" + cache_key.to_s) & 0x7fffffff
            i = shuffled.length - 1
            while i > 0
                state = (state * 1103515245 + 12345) & 0x7fffffff
                j = state % i
                tmp = shuffled[i]; shuffled[i] = shuffled[j]; shuffled[j] = tmp
                i -= 1
            end
            ids.each_with_index { |id, idx| result[id] = shuffled[idx] }
        end
        @permutation_maps[cache_key] = result
    end

    def self.region_troop_pool(map_id)
        REGION_TROOP_POOLS[region_for_map(map_id)] || []
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    def self.original_troop_id(interpreter)
        params = interpreter.instance_variable_get(:@params) || []
        if params[0].to_i == 0
            params[1].to_i
        elsif params[0].to_i == 1 && defined?($game_variables) && $game_variables
            $game_variables[params[1].to_i].to_i
        else
            0
        end
    end

    def self.random_troop(interpreter)
        mid = map_id(interpreter)
        original_id = original_troop_id(interpreter)

        if regional_mode?
            ids = region_troop_pool(mid).select { |id| troop_pool.include?(id) }
            return original_id if original_id > 0 && !ids.include?(original_id)
            return nil if ids.empty? || original_id <= 0
            permutation_for_ids(ids, "region:" + region_for_map(mid).to_s + ":troop")[original_id] || original_id
        else
            pick(troop_pool, "enemy:#{mid}:#{interpreter.instance_variable_get(:@event_id)}:#{interpreter.instance_variable_get(:@index)}")
        end
    end

    #--------------------------------------------------------------------

    #--------------------------------------------------------------------
    ALL_TRANSFER_EDGES = {1=>[1, 51],2=>[52, 5],3=>[4, 59],4=>[5, 6, 56, 3, 130],5=>[12, 166],6=>[4, 8],7=>[110, 7],8=>[6, 153, 151],9=>[153, 9, 155, 23, 150, 17],10=>[125, 11],11=>[10, 114, 13, 11],12=>[66, 69, 5],13=>[14, 11],14=>[13, 14, 15],15=>[14, 139],16=>[63],17=>[9],18=>[73],19=>[77],20=>[67, 21],21=>[20, 70],22=>[69],23=>[9, 107],24=>[156, 157],25=>[56, 86],26=>[28, 93, 113, 27],27=>[26, 27],28=>[26, 201, 117],29=>[22, 34, 348],30=>[92, 95, 102, 31],31=>[32, 105, 107, 146, 108, 261],32=>[31, 111],33=>[184, 58, 37, 34, 35],34=>[34, 62, 33, 61],35=>[33, 36, 104],36=>[35, 135, 134],37=>[37, 33, 63, 65, 64],38=>[64, 72, 73, 71],39=>[40, 71],40=>[39],41=>[73, 75],42=>[82, 115, 84],43=>[160],44=>[161, 65],45=>[161, 163],46=>[57],47=>[55, 126],48=>[101, 171],49=>[178],50=>[176, 67],51=>[53, 51, 1, 54, 52],52=>[51, 2],53=>[51, 55, 132, 53, 67],54=>[51],55=>[53, 47],56=>[5, 4, 25],57=>[177, 46, 165, 169, 260, 275],58=>[5, 33],59=>[3],60=>[170],61=>[34],62=>[34],63=>[37, 16],64=>[37, 38],65=>[44, 37],66=>[12, 67, 68],67=>[66, 67, 69, 68, 50],68=>[69, 66, 70, 20],69=>[68, 67, 69, 85, 12, 22],70=>[67],71=>[38, 39, 74, 87],72=>[38],73=>[38, 41, 18],74=>[71, 74, 37],75=>[41, 76, 77],76=>[75, 200],77=>[78, 81, 19, 75],78=>[77, 79],79=>[78, 80],80=>[79],81=>[77, 82, 19],82=>[81, 42, 83],83=>[84, 82],84=>[42, 83],85=>[69],86=>[91, 129, 93, 25],87=>[71, 87, 88],88=>[87, 88, 89],89=>[88, 89, 90],90=>[89, 74, 90],91=>[86, 92],92=>[91, 30],93=>[86, 94, 26, 201],94=>[93],95=>[30, 105, 103, 95],96=>[102],99=>[1],100=>[101, 100],101=>[48, 152, 100],102=>[103, 30, 96, 106],103=>[95, 102],104=>[35],105=>[95, 31],106=>[102],107=>[31, 23, 304],108=>[31, 109, 180],109=>[108, 180],110=>[1, 49, 97],111=>[32],112=>[114, 199],113=>[26, 252],114=>[11, 112],115=>[42, 116],116=>[115],117=>[28, 118],118=>[119, 117, 123, 124, 120, 122, 140],119=>[118],120=>[118],121=>[101],122=>[118],123=>[118, 124],124=>[123, 118, 125],125=>[124, 10],126=>[47, 127, 182],127=>[126, 128, 133],128=>[127, 129],129=>[128, 86],130=>[4, 131],131=>[56],132=>[53],133=>[127],134=>[142, 148, 36, 134],135=>[36, 145, 148, 144, 143],136=>[37],137=>[143, 26],138=>[148],139=>[15, 141],140=>[118],141=>[139, 196],142=>[134, 143],143=>[142, 135, 137],144=>[145, 135, 147],145=>[135, 144],146=>[31],147=>[144, 183],148=>[135, 134, 138],149=>[155, 156],150=>[9],151=>[8],152=>[101, 181, 198, 202],153=>[8, 9],154=>[155],155=>[9, 154, 155, 149],156=>[149, 24],157=>[24, 158],158=>[157, 159, 160],159=>[160, 158],160=>[159, 160, 158, 43],161=>[45, 44, 162],162=>[161],163=>[164],164=>[164, 46],165=>[57, 168, 167, 173, 174, 202],166=>[5],167=>[168, 165, 167],168=>[170, 167, 165, 169],169=>[168, 57],170=>[168, 60],171=>[172],172=>[175],173=>[165],174=>[165],175=>[121],176=>[50],177=>[57],178=>[49, 273],179=>[179, 121, 189],180=>[108, 261],181=>[152, 181],182=>[126, 311],183=>[147],184=>[33],185=>[7],186=>[187],187=>[121],189=>[189, 195],191=>[192],192=>[121],193=>[193, 179],194=>[273, 194, 179, 193],195=>[186],196=>[141, 197],197=>[196],198=>[152, 215],199=>[199, 112],200=>[76],201=>[28, 93],202=>[152, 165, 408],215=>[198],252=>[113, 252],260=>[57, 274],261=>[31, 261],271=>[291],273=>[178, 194, 273],274=>[260],275=>[57, 276],276=>[277, 275],277=>[276, 279],279=>[277],291=>[292],292=>[271],304=>[310, 107],310=>[312],311=>[182],312=>[310, 323, 317, 313, 316, 328],313=>[314, 316],314=>[313, 310],316=>[312, 319, 317, 318],317=>[312, 316, 319, 321, 325, 310],318=>[316],319=>[316, 321, 317, 320],320=>[319],321=>[322, 319, 317, 324, 358],322=>[321],323=>[312],324=>[321],325=>[326],326=>[327],327=>[310],328=>[329, 312],329=>[328, 330],330=>[348, 329],331=>[348, 332],332=>[331, 333],333=>[332, 335, 334],334=>[333, 338],335=>[333, 337],336=>[337, 343, 341],337=>[335, 336],338=>[334, 340],339=>[342, 347, 345],340=>[338, 343],341=>[341, 336],342=>[344, 339],343=>[340, 344, 336],344=>[343, 342],345=>[339, 409],346=>[359, 350, 409, 410],347=>[349, 351, 409, 339, 410],348=>[331],349=>[347],350=>[346],351=>[347, 352],352=>[351, 353],353=>[375, 352, 356, 377, 376, 354, 355],354=>[353],355=>[353],356=>[378, 353, 360, 356],357=>[410],358=>[321],359=>[346],360=>[356, 361],361=>[360, 362],362=>[363],363=>[364, 369],364=>[365, 369],365=>[366, 369],366=>[367, 369],367=>[368, 369],368=>[369],369=>[368, 370],370=>[371, 369],371=>[372],372=>[373],373=>[372, 373, 374],374=>[392, 393, 394, 395, 396, 398, 399, 400, 402, 401, 374, 390, 387],375=>[353],376=>[353],377=>[353],378=>[356],389=>[391],390=>[389],409=>[347, 345, 346, 410],410=>[357, 409, 347, 346]}
    VANILLA_REACHABLE_MAPS = [1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15, 17, 20, 21, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 43, 47, 50, 51, 52, 53, 54, 55, 56, 59, 66, 67, 68, 69, 70, 85, 86, 91, 92, 93, 94, 95, 96, 102, 103, 105, 106, 107, 108, 109, 111, 112, 113, 114, 117, 118, 119, 120, 122, 123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 139, 140, 141, 146, 149, 150, 151, 153, 154, 155, 156, 157, 158, 159, 160, 166, 176, 180, 182, 196, 197, 199, 201, 252, 261, 304, 310, 311, 312, 313, 314, 316, 317, 318, 319, 320, 321, 322, 323, 324, 325, 326, 327, 328, 329, 330, 331, 332, 333, 334, 335, 336, 337, 338, 339, 340, 341, 342, 343, 344, 345, 346, 347, 348, 349, 350, 351, 352, 353, 354, 355, 356, 357, 358, 359, 360, 361, 362, 363, 364, 365, 366, 367, 368, 369, 370, 371, 372, 373, 374, 375, 376, 377, 378, 387, 389, 390, 391, 392, 393, 394, 395, 396, 398, 399, 400, 401, 402, 409, 410]
    DOOR_ENDPOINTS = [["11:51:1:11:51:31",11,6,42,2,0,0],["11:52:1:11:6:42",11,51,31,2,0,0],["12:5:11:69:5:33",12,7,8,2,2,1],["69:15:12:12:7:8",69,5,33,2,2,1],["50:2:0:176:12:26",50,12,26,0,2,2],["176:3:0:50:12:26",176,12,26,0,2,2],["66:25:11:68:10:9",66,57,6,2,2,3],["68:3:11:66:57:6",68,10,9,2,2,3],["68:2:11:69:5:18",68,40,9,2,2,4],["69:2:11:68:40:9",69,5,18,2,2,4],["68:7:11:69:10:44",68,9,28,2,2,5],["69:11:11:68:9:28",69,10,44,2,2,5],["100:108:0:100:33:53",100,33,11,4,2,6],["100:109:0:100:33:11",100,33,53,4,2,6],["100:110:0:100:7:11",100,7,53,6,2,7],["100:111:0:100:7:53",100,7,11,6,2,7],["347:16:10:409:16:40",347,13,46,2,0,8],["409:34:10:347:13:46",409,16,40,2,0,8],["3:13:13:59:15:14",3,6,3,0,0,9],["59:2:1:3:6:3",59,15,14,8,2,9],["5:23:10:12:14:23",5,20,7,0,0,10],["12:6:1:5:20:7",12,14,23,8,0,10],["8:48:14:151:14:43",8,41,10,2,0,11],["151:3:1:8:41:10",151,14,43,8,2,11],["9:13:11:155:40:36",9,18,66,0,0,12],["155:3:1:9:18:66",155,40,36,8,0,12],["9:15:12:150:9:18",9,44,63,2,2,13],["150:2:2:9:44:63",150,9,18,8,2,13],["12:3:12:66:21:43",12,21,8,2,0,14],["66:12:1:12:21:8",66,21,43,0,2,14],["13:8:1:14:14:29",13,21,27,8,0,15],["14:3:1:13:21:27",14,14,29,2,0,15],["14:4:1:14:36:8",14,10,8,8,0,16],["14:5:1:14:10:8",14,36,8,2,0,16],["14:6:1:14:66:29",14,40,28,8,0,17],["14:7:1:14:40:28",14,66,29,2,0,17],["14:8:1:15:16:10",14,61,8,8,0,18],["15:3:1:14:61:8",15,16,10,2,0,18],["20:8:11:21:9:29",20,17,25,2,0,19],["21:2:1:20:17:25",21,9,29,8,2,19],["26:4:2:28:22:13",26,7,38,6,2,20],["28:5:2:26:7:38",28,22,13,2,2,20],["28:5:2:201:7:38",28,22,13,2,2,21],["201:4:2:28:22:13",201,7,38,6,2,21],["31:90:2:261:3:3",31,87,42,8,0,22],["261:4:1:31:87:42",261,3,3,2,2,22],["33:3:11:34:27:68",33,36,8,2,0,23],["34:23:1:33:36:8",34,27,68,8,0,23],["36:7:17:135:14:33",36,11,15,0,0,24],["135:11:1:36:11:15",135,14,33,8,0,24],["36:8:1:134:32:38",36,20,9,0,0,25],["134:17:1:36:20:9",134,32,38,0,0,25],["37:13:1:37:0:13",37,63,13,0,0,26],["37:14:1:37:63:13",37,0,13,6,0,26],["41:6:13:75:16:68",41,15,21,2,0,27],["75:4:1:41:15:21",75,16,68,8,0,27],["50:8:1:67:126:17",50,12,53,8,2,28],["67:35:11:50:12:53",67,126,17,0,0,28],["57:23:52:165:19:33",57,15,7,2,0,29],["165:9:1:57:15:7",165,19,33,8,0,29],["66:21:11:67:11:23",66,43,18,2,0,30],["67:5:1:66:43:18",67,11,23,0,2,30],["66:24:11:67:53:23",66,40,34,0,0,31],["67:7:1:66:40:34",67,53,23,0,2,31],["66:26:11:67:29:23",66,51,18,0,0,32],["67:6:1:66:51:18",67,29,23,0,2,32],["69:12:13:69:30:38",69,30,44,2,0,33],["69:13:1:69:30:44",69,30,38,8,2,33],["69:14:11:85:12:117",69,30,23,0,0,34],["85:3:1:69:30:23",85,12,117,8,2,34],["112:2:1:114:25:3",112,26,18,8,2,35],["114:28:11:112:26:18",114,25,3,2,0,35],["115:4:11:116:17:28",115,11,11,2,0,36],["116:5:1:115:11:11",116,17,28,8,0,36],["134:11:11:142:12:53",134,7,2,0,0,37],["142:2:1:134:7:2",142,12,53,8,2,37],["160:4:1:160:14:21",160,32,28,8,0,38],["160:14:10:160:32:28",160,14,21,0,0,38],["164:6:1:164:21:32",164,21,32,8,2,39],["164:9:1:164:21:32",164,21,32,8,2,39],["165:14:11:167:17:38",165,19,3,0,0,40],["167:4:1:165:19:3",167,17,38,0,0,40],["328:3:15:329:15:28",328,11,36,2,0,41],["329:113:1:328:11:36",329,15,28,8,2,41],["346:9:12:359:11:23",346,9,7,2,0,42],["359:7:1:346:9:7",359,11,23,8,2,42],["356:3:5:378:8:6",356,20,8,2,0,43],["378:1:12:356:20:8",378,8,6,0,0,43],["1:6:15:1:15:43",1,20,54,2,0,44],["1:31:11:1:20:54",1,15,43,2,2,44],["1:85:11:51:54:63",1,25,23,2,0,45],["51:19:1:1:25:23",51,54,63,0,0,45],["2:9:1:52:18:7",2,70,26,8,0,46],["52:18:21:2:70:26",52,18,7,0,0,46],["3:7:1:4:78:16",3,1,16,0,0,47],["4:13:1:3:1:16",4,78,16,0,0,47],["4:6:1:6:37:73",4,49,1,2,2,48],["6:9:2:4:49:1",6,37,73,0,0,48],["4:18:1:130:11:38",4,65,11,0,0,49],["130:3:1:4:65:11",130,11,38,0,0,49],["5:22:13:166:11:18",5,10,39,0,0,50],["166:5:1:5:10:39",166,11,18,8,2,50],["6:12:1:8:36:71",6,39,1,2,0,51],["8:4:1:6:39:1",8,36,71,8,0,51],["8:8:1:153:11:48",8,8,1,2,0,52],["153:7:1:8:8:1",153,11,48,8,0,52],["9:4:1:153:14:3",9,19,88,8,2,53],["153:9:2:9:19:88",153,14,3,2,0,53],["9:14:12:23:15:11",9,49,83,0,0,54],["23:6:1:9:49:83",23,15,11,0,2,54],["10:12:1:125:4:15",10,31,1,0,0,55],["125:9:3:10:31:1",125,4,15,0,0,55],["10:13:1:125:3:15",10,30,1,0,0,56],["125:8:3:10:30:1",125,3,15,0,0,56],["10:39:1:11:61:40",10,13,96,0,0,57],["11:2:3:10:13:96",11,61,40,0,0,57],["11:10:1:114:49:22",11,31,9,2,0,58],["114:4:1:11:31:9",114,49,22,8,0,58],["11:12:1:114:13:22",11,11,9,2,0,59],["114:7:1:11:11:9",114,13,22,8,0,59],["11:14:2:13:43:25",11,1,44,6,0,60],["13:9:1:11:1:44",13,43,25,4,0,60],["15:4:1:139:72:5",15,15,29,8,0,61],["139:4:1:15:15:29",139,72,5,2,0,61],["16:5:1:63:19:5",16,6,17,8,0,62],["63:25:13:16:6:17",63,19,5,2,0,62],["18:2:1:73:20:12",18,8,18,8,0,63],["73:18:5:18:8:18",73,20,12,0,0,63],["19:6:1:77:7:6",19,3,1,2,0,64],["77:6:1:19:3:1",77,7,6,0,0,64],["22:5:2:69:41:41",22,13,15,8,2,65],["69:57:11:22:13:15",69,41,41,2,0,65],["23:7:1:107:24:8",23,33,91,8,2,66],["107:6:4:23:33:91",107,24,8,0,0,66],["24:4:1:156:31:13",24,12,23,0,2,67],["156:2:12:24:12:23",156,31,13,0,0,67],["24:5:3:157:14:62",24,12,13,4,0,68],["157:2:1:24:12:13",157,14,62,6,2,68],["25:6:1:56:24:108",25,13,14,0,0,69],["56:43:1:25:13:14",56,24,108,8,0,69],["25:10:1:86:1:18",25,28,26,4,0,70],["86:17:1:25:28:26",86,1,18,6,0,70],["26:11:1:93:30:1",26,15,68,8,0,71],["93:10:1:26:15:68",93,30,1,2,0,71],["26:16:2:113:1:20",26,26,66,4,0,72],["113:3:1:26:26:66",113,1,20,6,2,72],["26:17:14:27:13:18",26,16,2,0,0,73],["27:2:1:26:16:2",27,13,18,8,2,73],["28:78:1:117:48:52",28,1,14,6,0,74],["117:4:1:28:1:14",117,48,52,0,0,74],["30:10:2:92:32:16",30,5,7,2,0,75],["92:4:2:30:5:7",92,32,16,8,0,75],["30:11:2:95:3:1",30,36,28,8,0,76],["95:3:2:30:36:28",95,3,1,2,0,76],["30:13:2:102:1:19",30,68,14,4,0,77],["102:5:2:30:68:14",102,1,19,6,0,77],["31:3:2:32:18:26",31,30,37,8,2,78],["32:6:2:31:30:37",32,18,26,8,2,78],["31:29:1:107:16:43",31,50,1,2,0,79],["107:2:1:31:50:1",107,16,43,8,0,79],["31:32:1:146:20:19",31,1,67,6,0,80],["146:2:1:31:1:67",146,20,19,4,0,80],["31:26:2:105:19:9",31,7,15,8,0,81],["105:4:1:31:7:15",105,19,9,2,2,81],["31:35:1:108:1:33",31,98,56,4,0,82],["108:2:1:31:98:56",108,1,33,6,0,82],["32:10:12:111:15:20",32,17,4,0,0,83],["111:2:1:32:17:4",111,15,20,0,2,83],["33:13:6:184:12:7",33,35,93,8,0,84],["184:2:1:33:35:93",184,12,7,8,2,84],["33:16:1:58:1:28",33,68,93,0,0,85],["58:6:1:33:68:93",58,1,28,0,0,85],["33:19:1:37:63:56",33,1,89,6,0,86],["37:12:1:33:1:89",37,63,56,0,0,86],["34:111:1:62:24:30",34,27,28,0,0,87],["62:32:1:34:27:28",62,24,30,8,0,87],["34:170:1:61:6:44",34,7,9,8,0,88],["61:25:1:34:7:9",61,6,44,2,0,88],["35:7:1:36:11:33",35,3,1,2,0,89],["36:6:1:35:3:1",36,11,33,8,0,89],["35:68:1:104:14:28",35,57,1,2,0,90],["104:3:1:35:57:1",104,14,28,8,0,90],["37:20:1:63:18:53",37,12,38,2,0,91],["63:17:1:37:12:38",63,18,53,8,0,91],["37:21:1:63:44:4",37,30,5,2,0,92],["63:16:1:37:30:5",63,44,4,2,0,92],["37:22:1:65:21:1",37,4,63,0,0,93],["65:47:1:37:4:63",65,21,1,2,0,93],["37:25:1:64:1:14",37,63,16,0,0,94],["64:3:1:37:63:16",64,1,14,6,0,94],["38:5:1:64:22:1",38,62,39,0,0,95],["64:7:1:38:62:39",64,22,1,2,0,95],["38:8:1:72:10:1",38,27,39,8,0,96],["72:3:1:38:27:39",72,10,1,2,0,96],["38:9:1:72:9:1",38,26,39,8,0,97],["72:2:1:38:26:39",72,9,1,2,0,97],["38:10:1:73:38:17",38,1,17,6,0,98],["73:2:1:38:1:17",73,38,17,4,0,98],["38:12:1:71:17:38",38,72,1,2,0,99],["71:2:1:38:72:1",71,17,38,8,0,99],["39:104:1:71:69:1",39,40,43,8,0,100],["71:4:1:39:40:43",71,69,1,2,0,100],["41:3:1:73:6:1",41,15,35,8,0,101],["73:5:1:41:15:35",73,6,1,2,0,101],["41:6:11:75:16:68",41,15,21,2,0,102],["75:2:1:41:15:21",75,16,68,8,0,102],["42:8:1:82:38:32",42,1,29,6,0,103],["82:4:1:42:1:29",82,38,32,4,0,103],["42:10:1:82:38:14",42,1,10,6,0,104],["82:6:1:42:1:10",82,38,14,4,0,104],["42:12:1:115:11:19",42,19,1,2,0,105],["115:3:1:42:19:1",115,11,19,8,0,105],["42:13:1:84:6:28",42,49,1,2,0,106],["84:3:1:42:49:1",84,6,28,8,0,106],["43:2:1:160:36:1",43,15,43,0,0,107],["160:6:1:43:15:43",160,36,1,0,0,107],["44:4:1:161:120:1",44,11,23,0,0,108],["161:104:1:44:11:23",161,120,1,0,0,108],["44:10:1:161:70:2",44,1,3,6,0,109],["161:2:1:44:1:3",161,70,2,0,0,109],["44:21:7:65:3:100",44,24,3,2,2,110],["65:2:6:44:24:3",65,3,100,2,2,110],["45:7:3:161:1:147",45,38,45,0,0,111],["161:101:1:45:38:45",161,1,147,0,0,111],["46:3:1:57:14:88",46,14,4,2,0,112],["57:20:42:46:14:4",57,14,88,8,0,112],["47:2:4:55:33:10",47,6,3,0,0,113],["55:11:1:47:6:3",55,33,10,0,2,113],["47:4:1:126:1:10",47,21,45,4,0,114],["126:8:1:47:21:45",126,1,10,6,0,114],["48:2:1:101:21:12",48,14,178,0,0,115],["101:6:11:48:14:178",101,21,12,0,0,115],["49:55:1:178:22:35",49,22,3,2,0,116],["178:2:1:49:22:3",178,22,35,8,0,116],["50:6:0:176:12:26",50,12,26,0,2,117],["176:4:0:50:12:26",176,12,26,0,2,117],["50:7:0:176:12:26",50,12,26,0,2,118],["176:5:0:50:12:26",176,12,26,0,2,118],["50:9:1:67:126:17",50,12,53,8,2,119],["67:35:11:50:12:53",67,126,17,0,0,119],["51:3:13:53:23:78",51,23,59,2,0,120],["53:14:1:51:23:59",53,23,78,8,0,120],["51:20:11:54:10:19",51,38,30,0,0,121],["54:3:1:51:38:30",54,10,19,0,0,121],["53:33:3:55:13:96",53,8,25,0,0,122],["55:9:1:53:8:25",55,13,96,0,0,122],["53:45:20:132:30:36",53,48,24,0,0,123],["132:3:1:53:48:24",132,30,36,8,0,123],["53:50:10:53:51:25",53,23,38,8,0,124],["53:51:5:53:23:38",53,51,25,8,0,124],["53:55:10:53:24:21",53,15,38,8,0,125],["53:69:5:53:15:38",53,24,21,8,0,125],["57:14:13:177:12:78",57,14,35,0,0,126],["177:3:1:57:14:35",177,12,78,0,0,126],["57:61:7:169:8:11",57,4,79,2,2,127],["169:10:7:57:4:79",169,8,11,2,2,127],["57:102:1:260:1:8",57,30,53,4,0,128],["260:7:1:57:30:53",260,1,8,6,0,128],["57:104:1:275:38:8",57,1,53,6,0,129],["275:5:1:57:1:53",275,38,8,4,0,129],["60:5:1:170:35:16",60,19,1,0,0,130],["170:11:1:60:19:1",170,35,16,0,0,130],["66:27:1:67:1:14",66,26,10,0,0,131],["67:20:1:66:26:10",67,1,14,0,0,131],["71:7:3:74:12:28",71,4,1,2,0,132],["74:2:1:71:4:1",74,12,28,8,0,132],["71:7:7:87:15:28",71,4,1,2,0,133],["87:3:1:71:4:1",87,15,28,8,0,133],["74:13:6:74:12:13",74,12,13,8,2,134],["74:13:5:74:12:13",74,12,13,8,2,134],["75:11:1:76:1:28",75,21,33,4,0,135],["76:4:1:75:21:33",76,1,28,6,0,135],["75:12:2:77:18:37",75,11,33,6,0,136],["77:9:1:75:11:33",77,18,37,4,0,136],["75:13:1:76:1:7",75,21,15,4,0,137],["76:3:1:75:21:15",76,1,7,6,0,137],["75:14:1:77:18:20",75,11,23,6,0,138],["77:8:1:75:11:23",77,18,20,4,0,138],["75:15:1:77:18:5",75,11,12,6,0,139],["77:10:1:75:11:12",77,18,5,4,0,139],["76:83:1:200:1:12",76,21,16,0,0,140],["200:4:1:76:21:16",200,1,12,0,0,140],["77:2:1:78:5:33",77,7,3,2,0,141],["78:5:1:77:7:3",78,5,33,8,0,141],["77:4:1:78:4:33",77,6,3,2,0,142],["78:6:1:77:6:3",78,4,33,8,0,142],["77:6:1:81:3:1",77,7,6,0,0,143],["81:6:1:77:7:6",81,3,1,2,0,143],["77:7:1:81:2:1",77,6,6,0,0,144],["81:7:1:77:6:6",81,2,1,2,0,144],["78:7:1:79:11:33",78,23,28,4,0,145],["79:3:1:78:23:28",79,11,33,6,0,145],["78:8:1:79:11:18",78,23,8,4,0,146],["79:4:1:78:23:8",79,11,18,6,0,146],["81:8:6:82:12:1",81,23,9,2,0,147],["82:3:1:81:23:9",82,12,1,8,0,147],["82:8:1:83:3:3",82,3,26,2,0,148],["83:6:2:82:3:26",83,3,3,2,0,148],["83:4:1:84:54:28",83,40,1,2,0,149],["84:7:1:83:40:1",84,54,28,8,0,149],["86:5:1:91:8:14",86,30,13,2,0,150],["91:4:1:86:30:13",91,8,14,8,0,150],["86:6:1:91:44:14",86,58,13,2,0,151],["91:5:1:86:58:13",91,44,14,8,0,151],["86:7:3:129:34:89",86,60,73,2,0,152],["129:6:1:86:60:73",129,34,89,8,0,152],["86:10:1:93:1:46",86,68,45,4,0,153],["93:5:1:86:68:45",93,1,46,6,0,153],["87:12:1:88:28:15",87,1,15,6,0,154],["88:3:1:87:1:15",88,28,15,4,0,154],["88:13:1:89:15:1",88,15,28,8,0,155],["89:3:1:88:15:28",89,15,1,2,0,155],["89:13:1:90:1:15",89,28,15,4,0,156],["90:3:1:89:28:15",90,1,15,6,0,156],["91:6:1:92:7:18",91,11,7,2,0,157],["92:3:1:91:11:7",92,7,18,8,0,157],["93:8:1:94:10:18",93,25,44,2,0,158],["94:3:1:93:25:44",94,10,18,8,0,158],["93:10:1:201:15:68",93,30,1,2,0,159],["201:3:1:93:30:1",201,15,68,8,0,159],["95:5:1:105:16:32",95,36,25,2,0,160],["105:3:1:95:36:25",105,16,32,8,0,160],["95:7:1:103:27:28",95,27,18,2,0,161],["103:26:2:95:27:18",103,27,28,8,0,161],["95:32:1:95:10:10",95,42,11,8,2,162],["95:36:11:95:42:11",95,10,10,2,0,162],["96:5:1:102:8:1",96,42,38,8,0,163],["102:10:2:96:42:38",102,8,1,2,0,163],["96:3:2:102:33:20",96,1,16,6,0,164],["102:8:2:96:1:16",102,33,20,4,0,164],["100:8:1:101:31:36",100,20,9,2,1,165],["101:18:5:100:20:9",101,31,36,6,1,165],["101:13:1:152:6:7",101,15,40,0,0,166],["152:30:1:101:15:40",152,6,7,2,0,166],["102:11:2:106:12:21",102,19,10,2,0,167],["106:2:1:102:19:10",106,12,21,8,0,167],["102:2:2:103:68:28",102,17,22,2,0,168],["103:29:2:102:17:22",103,68,28,8,0,168],["107:22:2:304:15:44",107,39,31,8,2,169],["304:5:2:107:39:31",304,15,44,8,2,169],["108:5:1:109:15:68",108,41,1,2,0,170],["109:4:1:108:41:1",109,15,68,8,0,170],["108:5:1:180:15:68",108,41,1,2,0,171],["180:4:1:108:41:1",180,15,68,8,0,171],["113:9:2:252:3:5",113,29,20,4,0,172],["252:2:2:113:29:20",252,3,5,2,0,172],["117:6:1:118:33:9",117,1,58,6,0,173],["118:4:1:117:1:58",118,33,9,4,0,173],["118:3:2:119:25:48",118,17,5,0,2,174],["119:5:2:118:17:5",119,25,48,8,2,174],["118:5:1:123:28:22",118,1,29,0,0,175],["123:5:1:118:1:29",123,28,22,0,0,175],["118:6:1:124:56:4",118,1,4,0,0,176],["124:4:1:118:1:4",124,56,4,0,0,176],["118:7:1:120:29:13",118,1,9,0,0,177],["120:4:1:118:1:9",120,29,13,0,0,177],["118:8:1:122:29:12",118,1,14,0,0,178],["122:3:1:118:1:14",122,29,12,0,0,178],["118:9:1:123:28:12",118,1,19,0,0,179],["123:4:1:118:1:19",123,28,12,0,0,179],["118:91:2:140:11:18",118,5,1,0,2,180],["140:3:2:118:5:1",140,11,18,0,2,180],["123:6:1:124:56:11",123,1,12,0,0,181],["124:3:1:123:1:12",124,56,11,0,0,181],["124:5:2:125:14:22",124,12,15,0,2,182],["125:3:2:124:12:15",125,14,22,8,2,182],["126:12:1:127:1:14",126,108,12,4,0,183],["127:3:1:126:108:12",127,1,14,6,0,183],["126:52:1:182:28:10",126,46,4,6,0,184],["182:4:1:126:46:4",182,28,10,4,0,184],["126:57:1:182:15:10",126,37,4,4,0,185],["182:6:1:126:37:4",182,15,10,6,0,185],["127:6:1:128:1:5",127,40,14,4,0,186],["128:4:1:127:40:14",128,1,5,6,0,186],["127:9:1:133:14:23",127,26,13,2,0,187],["133:2:1:127:26:13",133,14,23,8,0,187],["128:5:4:129:32:11",128,22,5,2,0,188],["129:5:1:128:22:5",129,32,11,0,2,188],["134:15:1:148:35:3",134,16,38,0,0,189],["148:10:1:134:16:38",148,35,3,0,0,189],["134:16:1:148:34:3",134,15,38,0,0,190],["148:11:1:134:15:38",148,34,3,0,0,190],["135:14:1:145:63:9",135,1,27,0,0,191],["145:4:1:135:1:27",145,63,9,0,0,191],["135:17:1:148:1:28",135,28,27,0,0,192],["148:3:1:135:28:27",148,1,28,0,0,192],["135:19:1:148:1:8",135,28,15,0,0,193],["148:7:1:135:28:15",148,1,8,0,0,193],["135:25:1:144:28:4",135,1,15,0,0,194],["144:6:1:135:1:15",144,28,4,0,0,194],["135:29:1:143:12:14",135,14,4,0,0,195],["143:3:1:135:14:4",143,12,14,0,0,195],["138:2:1:148:13:26",138,14,28,0,0,196],["148:12:1:138:14:28",148,13,26,0,0,196],["139:10:1:141:12:35",139,38,125,8,2,197],["141:3:2:139:38:125",141,12,35,8,2,197],["141:4:1:196:12:18",141,12,1,2,0,198],["196:2:1:141:12:1",196,12,18,8,0,198],["142:3:1:143:32:23",142,12,1,0,0,199],["143:2:1:142:12:1",143,32,23,0,0,199],["144:3:1:145:33:3",144,14,28,0,2,200],["145:6:3:144:14:28",145,33,3,0,0,200],["144:10:1:147:68:52",144,1,12,0,0,201],["147:28:1:144:1:12",147,68,52,0,0,201],["147:60:5:183:9:9",147,53,40,8,2,202],["183:10:50:147:53:40",183,9,9,6,2,202],["149:2:1:155:30:5",149,14,31,8,0,203],["155:67:1:149:14:31",155,30,5,0,0,203],["149:3:11:156:31:63",149,13,13,0,2,204],["156:28:2:149:13:13",156,31,63,0,1,204],["152:31:1:181:23:20",152,1,14,0,0,205],["181:4:1:152:1:14",181,23,20,0,0,205],["152:75:1:198:6:4",152,3,16,0,0,206],["198:2:1:152:3:16",198,6,4,2,0,206],["152:37:11:202:31:10",152,50,14,2,1,207],["202:6:12:152:50:14",202,31,10,2,1,207],["154:2:1:155:54:9",154,15,40,0,0,208],["155:6:1:154:15:40",155,54,9,0,0,208],["154:5:15:155:31:3",154,21,21,2,0,209],["155:66:11:154:21:21",155,31,3,0,0,209],["155:8:17:155:99:16",155,60,23,2,0,210],["155:9:1:155:60:23",155,99,16,0,2,210],["157:3:1:158:32:38",157,37,7,0,2,211],["158:3:3:157:37:7",158,32,38,0,0,211],["158:4:1:159:52:14",158,9,43,0,0,212],["159:5:1:158:9:43",159,52,14,0,0,212],["158:5:1:160:41:28",158,23,1,0,0,213],["160:5:1:158:23:1",160,41,28,0,0,213],["159:4:2:160:14:28",159,41,14,0,0,214],["160:3:1:159:41:14",160,14,28,0,0,214],["161:109:1:162:1:24",161,138,141,0,0,215],["162:4:1:161:138:141",162,1,24,0,0,215],["165:13:1:168:8:48",165,3,3,0,0,216],["168:10:2:165:3:3",168,8,48,0,0,216],["165:15:1:173:12:15",165,7,8,2,0,217],["173:2:1:165:7:8",173,12,15,0,0,217],["165:16:1:174:12:18",165,31,8,0,0,218],["174:2:1:165:31:8",174,12,18,0,0,218],["165:37:2:202:18:21",165,35,3,2,1,219],["202:13:2:165:35:3",202,18,21,0,1,219],["167:2:1:168:19:11",167,6,6,0,0,220],["168:8:2:167:6:6",168,19,11,0,0,220],["168:7:2:170:20:28",168,38,8,0,0,221],["170:8:1:168:38:8",170,20,28,0,0,221],["168:12:2:169:10:18",168,29,8,0,0,222],["169:5:1:168:29:8",169,10,18,0,0,222],["178:3:1:273:24:34",178,21,12,2,0,223],["273:2:1:178:21:12",273,24,34,8,0,223],["182:8:1:311:14:23",182,15,9,2,0,224],["311:2:1:182:15:9",311,14,23,8,0,224],["194:2:1:273:15:8",194,13,34,8,0,225],["273:5:1:194:13:34",273,15,8,2,0,225],["196:3:11:197:11:48",196,16,3,2,0,226],["197:2:1:196:16:3",197,11,48,0,0,226],["198:18:1:215:6:4",198,6,20,0,0,227],["215:2:1:198:6:20",215,6,4,0,0,227],["260:13:6:274:12:15",260,18,25,2,0,228],["274:3:1:260:18:25",274,12,15,8,0,228],["275:7:1:276:15:18",275,6,6,2,0,229],["276:16:1:275:6:6",276,15,18,8,0,229],["275:8:1:276:14:18",275,5,6,2,0,230],["276:17:1:275:5:6",276,14,18,8,0,230],["310:21:1:312:9:8",310,7,23,8,0,231],["312:11:13:310:7:23",312,9,8,2,0,231],["312:12:15:323:9:18",312,4,35,2,0,232],["323:13:1:312:4:35",323,9,18,8,0,232],["312:20:2:317:10:9",312,38,10,2,2,233],["317:3:15:312:38:10",317,10,9,2,0,233],["312:21:1:316:8:18",312,50,32,2,0,234],["316:4:1:312:50:32",316,8,18,8,0,234],["312:45:1:328:11:88",312,23,1,2,0,235],["328:21:1:312:23:1",328,11,88,8,0,235],["312:46:1:328:12:88",312,24,1,2,0,236],["328:20:1:312:24:1",328,12,88,8,0,236],["313:7:14:314:11:7",313,57,5,2,0,237],["314:33:1:313:57:5",314,11,7,2,0,237],["316:7:1:319:10:20",316,8,6,2,0,238],["319:2:1:316:8:6",319,10,20,8,0,238],["316:13:2:317:10:9",316,27,9,2,2,239],["317:3:20:316:27:9",317,10,9,2,0,239],["316:14:14:318:50:18",316,47,9,2,0,240],["318:7:1:316:47:9",318,50,18,8,0,240],["316:15:14:318:10:18",316,33,9,2,0,241],["318:6:1:316:33:9",318,10,18,8,0,241],["317:3:25:319:36:9",317,10,9,2,0,242],["319:10:2:317:10:9",319,36,9,2,2,242],["317:3:30:321:25:10",317,10,9,2,0,243],["321:19:2:317:10:9",321,25,10,2,2,243],["319:5:1:321:12:19",319,11,5,2,0,244],["321:13:1:319:11:5",321,12,19,8,0,244],["319:14:13:320:11:38",319,49,9,2,0,245],["320:23:1:319:49:9",320,11,38,8,0,245],["319:15:13:320:43:38",319,62,9,2,0,246],["320:22:1:319:62:9",320,43,38,8,0,246],["321:3:12:322:16:38",321,51,10,2,0,247],["322:13:1:321:51:10",322,16,38,8,0,247],["321:31:12:324:10:28",321,66,10,2,0,248],["324:3:1:321:66:10",324,10,28,8,0,248],["321:24:12:358:11:23",321,30,10,2,0,249],["358:4:1:321:30:10",358,11,23,8,0,249],["329:128:16:330:33:92",329,15,10,2,0,250],["330:4:1:329:15:10",330,33,92,8,0,250],["331:10:13:348:52:18",331,6,6,2,0,251],["348:7:1:331:6:6",348,52,18,0,0,251],["331:14:1:332:1:21",331,28,10,4,0,252],["332:5:1:331:28:10",332,1,21,6,0,252],["332:10:1:333:1:10",332,118,22,4,0,253],["333:81:1:332:118:22",333,1,10,6,0,253],["333:87:1:335:11:28",333,23,1,2,0,254],["335:3:1:333:23:1",335,11,28,8,0,254],["333:90:1:334:9:1",333,24,23,8,0,255],["334:5:1:333:24:23",334,9,1,2,0,255],["334:10:1:338:1:11",334,23,31,4,0,256],["338:3:1:334:23:31",338,1,11,6,0,256],["335:7:1:337:12:18",335,13,1,2,0,257],["337:3:1:335:13:1",337,12,18,8,0,257],["336:9:1:337:12:1",336,48,498,8,0,258],["337:6:1:336:48:498",337,12,1,0,0,258],["336:25:1:343:19:38",336,50,1,2,0,259],["343:10:1:336:50:1",343,19,38,8,0,259],["336:32:1:341:10:17",336,34,200,2,0,260],["341:4:1:336:34:200",341,10,17,8,0,260],["338:9:1:340:7:101",338,16,5,2,0,261],["340:4:1:338:16:5",340,7,101,8,0,261],["339:5:1:342:22:1",339,11,18,8,0,262],["342:8:1:339:11:18",342,22,1,2,0,262],["339:9:1:347:14:88",339,11,1,2,0,263],["347:51:1:339:11:1",347,14,88,8,0,263],["339:13:13:345:6:48",339,33,10,2,0,264],["345:6:1:339:33:10",345,6,48,8,0,264],["340:5:1:343:2:9",340,54,10,2,0,265],["343:6:1:340:54:10",343,2,9,2,0,265],["342:3:1:344:28:14",342,1,76,6,0,266],["344:7:1:342:1:76",344,28,14,4,0,266],["343:7:1:344:1:14",343,43,9,4,0,267],["344:3:1:343:43:9",344,1,14,6,0,267],["345:25:1:409:33:82",345,1,19,6,0,268],["409:21:1:345:1:19",409,33,82,4,0,268],["346:11:1:350:16:7",346,7,48,8,0,269],["350:10:1:346:7:48",350,16,7,2,0,269],["346:14:1:409:2:57",346,21,11,4,0,270],["409:23:1:346:21:11",409,2,57,6,0,270],["346:17:1:410:30:98",346,1,22,6,0,271],["410:3:11:346:1:22",410,30,98,2,0,271],["347:21:1:349:33:70",347,1,49,6,0,272],["349:7:1:347:1:49",349,33,70,4,0,272],["347:25:1:349:33:23",347,1,25,6,0,273],["349:5:1:347:1:25",349,33,23,4,0,273],["347:28:1:351:12:23",347,16,1,2,0,274],["351:3:1:347:16:1",351,12,23,8,0,274],["347:97:1:410:33:14",347,1,17,6,0,275],["410:8:1:347:1:17",410,33,14,4,0,275],["351:6:2:352:12:38",351,12,2,2,0,276],["352:3:1:351:12:2",352,12,38,8,2,276],["352:4:1:353:23:108",352,12,5,2,1,277],["353:59:1:352:12:5",353,23,108,8,1,277],["353:56:11:375:9:13",353,18,52,0,0,278],["375:6:1:353:18:52",375,9,13,8,0,278],["353:60:1:356:1:16",353,58,26,4,0,279],["356:5:1:353:58:26",356,1,16,6,0,279],["353:55:11:377:9:13",353,40,57,0,0,280],["377:2:1:353:40:57",377,9,13,8,0,280],["353:70:11:376:9:13",353,43,33,0,0,281],["376:2:1:353:43:33",376,9,13,8,0,281],["353:71:11:354:9:13",353,18,43,0,0,282],["354:2:1:353:18:43",354,9,13,8,0,282],["353:72:1:355:9:13",353,6,45,0,0,283],["355:3:1:353:6:45",355,9,13,0,0,283],["356:2:5:378:8:6",356,20,8,2,0,284],["378:1:12:356:20:8",378,8,6,0,0,284],["356:26:1:360:1:36",356,78,23,4,0,285],["360:13:1:356:78:23",360,1,36,6,0,285],["357:20:1:410:4:21",357,10,30,8,0,286],["410:12:13:357:10:30",410,4,21,2,0,286],["360:17:1:361:20:28",360,14,21,2,0,287],["361:9:1:360:14:21",361,20,28,8,0,287],["368:4:2:369:6:1",368,9,19,0,0,288],["369:9:1:368:9:19",369,6,1,0,0,288],["369:11:1:370:1:14",369,21,15,0,0,289],["370:14:1:369:21:15",370,1,14,0,0,289],["373:2:5:373:21:13",373,21,13,8,2,290],["373:2:9:373:21:13",373,21,13,8,2,290],["373:2:13:373:21:13",373,21,13,8,2,291],["373:2:18:373:21:13",373,21,13,8,2,291],["409:29:1:410:33:62",409,1,40,6,0,292],["410:66:1:409:1:40",410,33,62,4,0,292],["19:7:1:77:6:6",19,3,1,2,0,293],["77:7:1:19:3:1",77,6,6,0,0,293],["30:12:2:95:4:1",30,36,28,8,0,294],["95:4:2:30:36:28",95,4,1,2,0,294],["33:64:1:35:11:68",33,9,2,2,0,295],["35:5:1:33:9:2",35,11,68,0,0,295],["79:5:1:80:15:28",79,16,8,2,0,296],["80:4:1:79:16:8",80,15,28,8,0,296],["137:2:1:143:12:8",137,10,31,0,0,297],["143:6:1:137:10:31",143,12,8,0,0,297],["164:10:1:164:21:32",164,21,32,8,2,298],["164:11:1:164:21:32",164,21,32,8,2,298],["165:12:1:168:7:48",165,3,3,0,0,299],["168:11:2:165:3:3",168,7,48,0,0,299],["167:3:1:168:18:11",167,6,6,0,0,300],["168:9:2:167:6:6",168,18,11,0,0,300],["199:2:68:199:22:9",199,21,11,2,2,301],["199:2:80:199:21:11",199,22,9,4,2,301],["260:13:11:274:12:15",260,18,25,2,2,302],["274:4:278:260:18:25",274,12,15,8,0,302],["3:6:1:4:78:16",3,1,16,0,0,303],["4:12:1:3:1:16",4,78,16,0,0,303],["3:8:1:4:78:16",3,1,16,0,0,304],["4:14:1:3:1:16",4,78,16,0,0,304],["4:7:1:6:37:73",4,49,1,2,2,305],["6:10:2:4:49:1",6,37,73,0,0,305],["4:8:1:6:37:73",4,49,1,2,2,306],["6:11:2:4:49:1",6,37,73,0,0,306],["6:13:1:8:36:71",6,39,1,2,0,307],["8:5:1:6:39:1",8,36,71,8,0,307],["6:14:1:8:36:71",6,39,1,2,0,308],["8:6:1:6:39:1",8,36,71,8,0,308],["8:7:1:153:11:48",8,8,1,2,0,309],["153:8:1:8:8:1",153,11,48,8,0,309],["11:11:1:114:49:22",11,31,9,2,0,310],["114:5:1:11:31:9",114,49,22,8,0,310],["11:13:1:114:13:22",11,11,9,2,0,311],["114:6:1:11:11:9",114,13,22,8,0,311],["11:15:2:13:43:25",11,1,44,6,0,312],["13:10:1:11:1:44",13,43,25,4,0,312],["25:9:1:86:1:18",25,28,26,4,0,313],["86:16:1:25:28:26",86,1,18,6,0,313],["25:11:1:86:1:18",25,28,26,4,0,314],["86:18:1:25:28:26",86,1,18,6,0,314],["26:6:1:93:30:1",26,15,68,8,0,315],["93:9:1:26:15:68",93,30,1,2,0,315],["28:77:1:117:48:52",28,1,14,6,0,316],["117:3:1:28:1:14",117,48,52,0,0,316],["28:79:1:117:48:52",28,1,14,6,0,317],["117:5:1:28:1:14",117,48,52,0,0,317],["30:9:2:92:32:16",30,5,7,2,0,318],["92:5:2:30:5:7",92,32,16,8,0,318],["30:14:2:102:1:19",30,68,14,4,0,319],["102:6:2:30:68:14",102,1,19,6,0,319],["31:27:2:105:19:9",31,7,15,8,0,320],["105:5:1:31:7:15",105,19,9,2,2,320],["31:30:1:107:16:43",31,50,1,2,0,321],["107:3:1:31:50:1",107,16,43,8,0,321],["31:31:1:107:16:43",31,50,1,2,0,322],["107:4:1:31:50:1",107,16,43,8,0,322],["31:28:2:105:19:9",31,7,15,8,0,323],["105:6:1:31:7:15",105,19,9,2,2,323],["31:33:1:108:1:33",31,98,56,4,0,324],["108:3:1:31:98:56",108,1,33,6,0,324],["31:36:1:108:1:33",31,98,56,4,0,325],["108:4:1:31:98:56",108,1,33,6,0,325],["33:15:1:58:1:28",33,68,93,0,0,326],["58:5:1:33:68:93",58,1,28,0,0,326],["33:17:1:58:1:28",33,68,93,0,0,327],["58:7:1:33:68:93",58,1,28,0,0,327],["34:110:1:62:24:30",34,27,28,0,0,328],["62:34:1:34:27:28",62,24,30,8,0,328],["34:112:1:62:24:30",34,27,28,0,0,329],["62:35:1:34:27:28",62,24,30,8,0,329],["35:69:1:104:14:28",35,57,1,2,0,330],["104:4:1:35:57:1",104,14,28,8,0,330],["37:23:1:65:21:1",37,4,63,0,0,331],["65:48:1:37:4:63",65,21,1,2,0,331],["37:24:1:65:21:1",37,4,63,0,0,332],["65:49:1:37:4:63",65,21,1,2,0,332],["37:26:1:64:1:14",37,63,16,0,0,333],["64:4:1:37:63:16",64,1,14,6,0,333],["37:27:1:64:1:14",37,63,16,0,0,334],["64:6:1:37:63:16",64,1,14,6,0,334],["38:6:1:64:22:1",38,62,39,0,0,335],["64:8:1:38:62:39",64,22,1,2,0,335],["38:7:1:64:22:1",38,62,39,0,0,336],["64:9:1:38:62:39",64,22,1,2,0,336],["38:11:1:73:38:17",38,1,17,6,0,337],["73:3:1:38:1:17",73,38,17,4,0,337],["38:13:1:71:17:38",38,72,1,2,0,338],["71:3:1:38:72:1",71,17,38,8,0,338],["39:105:1:71:69:1",39,40,43,8,0,339],["71:5:1:39:40:43",71,69,1,2,0,339],["39:106:1:71:69:1",39,40,43,8,0,340],["71:6:1:39:40:43",71,69,1,2,0,340],["41:4:1:73:6:1",41,15,35,8,0,341],["73:6:1:41:15:35",73,6,1,2,0,341],["41:5:1:73:6:1",41,15,35,8,0,342],["73:7:1:41:15:35",73,6,1,2,0,342],["42:9:1:82:38:32",42,1,29,6,0,343],["82:5:1:42:1:29",82,38,32,4,0,343],["42:11:1:82:38:14",42,1,10,6,0,344],["82:7:1:42:1:10",82,38,14,4,0,344],["42:14:1:84:6:28",42,49,1,2,0,345],["84:4:1:42:49:1",84,6,28,8,0,345],["44:3:1:161:120:1",44,11,23,0,0,346],["161:105:1:44:11:23",161,120,1,0,0,346],["44:6:1:161:120:1",44,11,23,0,0,347],["161:107:1:44:11:23",161,120,1,0,0,347],["45:8:3:161:1:147",45,38,45,0,0,348],["161:111:1:45:38:45",161,1,147,0,0,348],["47:3:1:126:1:10",47,21,45,4,0,349],["126:7:1:47:21:45",126,1,10,6,0,349],["47:5:1:126:1:10",47,21,45,4,0,350],["126:9:1:47:21:45",126,1,10,6,0,350],["57:103:1:260:1:8",57,30,53,4,0,351],["260:12:1:57:30:53",260,1,8,6,0,351],["57:105:1:275:38:8",57,1,53,6,0,352],["275:6:1:57:1:53",275,38,8,4,0,352],["60:6:1:170:35:16",60,19,1,0,0,353],["170:12:1:60:19:1",170,35,16,0,0,353],["60:7:1:170:35:16",60,19,1,0,0,354],["170:13:1:60:19:1",170,35,16,0,0,354],["71:8:3:74:12:28",71,4,1,2,0,355],["74:3:1:71:4:1",74,12,28,8,0,355],["71:8:7:87:15:28",71,4,1,2,0,356],["87:4:1:71:4:1",87,15,28,8,0,356],["71:9:7:87:15:28",71,4,1,2,0,357],["87:5:1:71:4:1",87,15,28,8,0,357],["83:3:1:84:54:28",83,40,1,2,0,358],["84:5:1:83:40:1",84,54,28,8,0,358],["83:5:1:84:54:28",83,40,1,2,0,359],["84:8:1:83:40:1",84,54,28,8,0,359],["86:9:1:93:1:46",86,68,45,4,0,360],["93:4:1:86:68:45",93,1,46,6,0,360],["86:11:1:93:1:46",86,68,45,4,0,361],["93:6:1:86:68:45",93,1,46,6,0,361],["87:13:1:88:28:15",87,1,15,6,0,362],["88:4:1:87:1:15",88,28,15,4,0,362],["87:14:1:88:28:15",87,1,15,6,0,363],["88:5:1:87:1:15",88,28,15,4,0,363],["88:12:1:89:15:1",88,15,28,8,0,364],["89:4:1:88:15:28",89,15,1,2,0,364],["88:14:1:89:15:1",88,15,28,8,0,365],["89:5:1:88:15:28",89,15,1,2,0,365],["89:12:1:90:1:15",89,28,15,4,0,366],["90:4:1:89:28:15",90,1,15,6,0,366],["89:14:1:90:1:15",89,28,15,4,0,367],["90:5:1:89:28:15",90,1,15,6,0,367],["93:9:1:201:15:68",93,30,1,2,0,368],["201:5:1:93:30:1",201,15,68,8,0,368],["95:6:1:105:16:32",95,36,25,2,0,369],["105:2:1:95:36:25",105,16,32,8,0,369],["95:8:1:103:27:28",95,27,18,2,0,370],["103:28:2:95:27:18",103,27,28,8,0,370],["95:9:1:103:27:28",95,27,18,2,0,371],["103:27:2:95:27:18",103,27,28,8,0,371],["96:2:2:102:33:20",96,1,16,6,0,372],["102:7:2:96:1:16",102,33,20,4,0,372],["96:4:2:102:33:20",96,1,16,6,0,373],["102:9:2:96:1:16",102,33,20,4,0,373],["102:3:2:103:68:28",102,17,22,2,0,374],["103:30:2:102:17:22",103,68,28,8,0,374],["102:4:2:103:68:28",102,17,22,2,0,375],["103:31:2:102:17:22",103,68,28,8,0,375],["108:6:1:109:15:68",108,41,1,2,0,376],["109:5:1:108:41:1",109,15,68,8,0,376],["108:6:1:180:15:68",108,41,1,2,0,377],["180:5:1:108:41:1",180,15,68,8,0,377],["108:7:1:109:15:68",108,41,1,2,0,378],["109:6:1:108:41:1",109,15,68,8,0,378],["108:7:1:180:15:68",108,41,1,2,0,379],["180:6:1:108:41:1",180,15,68,8,0,379],["126:11:1:127:1:14",126,108,12,4,0,380],["127:2:1:126:108:12",127,1,14,6,0,380],["126:13:1:127:1:14",126,108,12,4,0,381],["127:4:1:126:108:12",127,1,14,6,0,381],["127:5:1:128:1:5",127,40,14,4,0,382],["128:2:1:127:40:14",128,1,5,6,0,382],["127:7:1:128:1:5",127,40,14,4,0,383],["128:3:1:127:40:14",128,1,5,6,0,383],["135:13:1:145:63:9",135,1,27,0,0,384],["145:2:1:135:1:27",145,63,9,0,0,384],["135:15:1:145:63:9",135,1,27,0,0,385],["145:5:1:135:1:27",145,63,9,0,0,385],["135:16:1:148:1:28",135,28,27,0,0,386],["148:4:1:135:28:27",148,1,28,0,0,386],["135:18:1:148:1:28",135,28,27,0,0,387],["148:6:1:135:28:27",148,1,28,0,0,387],["135:20:1:148:1:8",135,28,15,0,0,388],["148:8:1:135:28:15",148,1,8,0,0,388],["135:23:1:148:1:8",135,28,15,0,0,389],["148:9:1:135:28:15",148,1,8,0,0,389],["135:24:1:144:28:4",135,1,15,0,0,390],["144:5:1:135:1:15",144,28,4,0,0,390],["135:26:1:144:28:4",135,1,15,0,0,391],["144:7:1:135:1:15",144,28,4,0,0,391],["135:30:1:143:12:14",135,14,4,0,0,392],["143:4:1:135:14:4",143,12,14,0,0,392],["135:31:1:143:12:14",135,14,4,0,0,393],["143:5:1:135:14:4",143,12,14,0,0,393],["144:9:1:147:68:52",144,1,12,0,0,394],["147:27:1:144:1:12",147,68,52,0,0,394],["144:11:1:147:68:52",144,1,12,0,0,395],["147:29:1:144:1:12",147,68,52,0,0,395],["152:32:1:181:23:20",152,1,14,0,0,396],["181:5:1:152:1:14",181,23,20,0,0,396],["161:108:1:162:1:24",161,138,141,0,0,397],["162:3:1:161:138:141",162,1,24,0,0,397],["161:110:1:162:1:24",161,138,141,0,0,398],["162:5:1:161:138:141",162,1,24,0,0,398],["168:2:2:170:20:28",168,38,8,0,0,399],["170:9:1:168:38:8",170,20,28,0,0,399],["178:4:1:273:24:34",178,21,12,2,0,400],["273:3:1:178:21:12",273,24,34,8,0,400],["178:5:1:273:24:34",178,21,12,2,0,401],["273:4:1:178:21:12",273,24,34,8,0,401],["261:15:84:261:29:18",261,29,18,2,2,402],["261:15:91:261:29:18",261,29,18,2,2,402],["312:22:1:316:8:18",312,50,32,2,0,403],["316:2:1:312:50:32",316,8,18,8,0,403],["312:23:1:316:8:18",312,50,32,2,0,404],["316:5:1:312:50:32",316,8,18,8,0,404],["316:8:1:319:10:20",316,8,6,2,0,405],["319:3:1:316:8:6",319,10,20,8,0,405],["316:9:1:319:10:20",316,8,6,2,0,406],["319:4:1:316:8:6",319,10,20,8,0,406],["319:6:1:321:12:19",319,11,5,2,0,407],["321:14:1:319:11:5",321,12,19,8,0,407],["319:7:1:321:12:19",319,11,5,2,0,408],["321:15:1:319:11:5",321,12,19,8,0,408],["331:11:1:332:1:21",331,28,10,4,0,409],["332:4:1:331:28:10",332,1,21,6,0,409],["331:15:1:332:1:21",331,28,10,4,0,410],["332:6:1:331:28:10",332,1,21,6,0,410],["332:8:1:333:1:10",332,118,22,4,0,411],["333:82:1:332:118:22",333,1,10,6,0,411],["332:11:1:333:1:10",332,118,22,4,0,412],["333:84:1:332:118:22",333,1,10,6,0,412],["333:88:1:335:11:28",333,23,1,2,0,413],["335:4:1:333:23:1",335,11,28,8,0,413],["333:89:1:335:11:28",333,23,1,2,0,414],["335:5:1:333:23:1",335,11,28,8,0,414],["333:91:1:334:9:1",333,24,23,8,0,415],["334:4:1:333:24:23",334,9,1,2,0,415],["335:6:1:337:12:18",335,13,1,2,0,416],["337:4:1:335:13:1",337,12,18,8,0,416],["336:10:1:337:12:1",336,48,498,8,0,417],["337:7:1:336:48:498",337,12,1,0,0,417],["336:18:1:337:12:1",336,48,498,8,0,418],["337:11:1:336:48:498",337,12,1,0,0,418],["336:27:1:343:19:38",336,50,1,2,0,419],["343:11:1:336:50:1",343,19,38,8,0,419],["336:29:1:343:19:38",336,50,1,2,0,420],["343:13:1:336:50:1",343,19,38,8,0,420],["339:6:1:342:22:1",339,11,18,8,0,421],["342:9:1:339:11:18",342,22,1,2,0,421],["339:8:1:342:22:1",339,11,18,8,0,422],["342:10:1:339:11:18",342,22,1,2,0,422],["339:10:1:347:14:88",339,11,1,2,0,423],["347:52:1:339:11:1",347,14,88,8,0,423],["339:12:1:347:14:88",339,11,1,2,0,424],["347:56:1:339:11:1",347,14,88,8,0,424],["342:4:1:344:28:14",342,1,76,6,0,425],["344:6:1:342:1:76",344,28,14,4,0,425],["343:8:1:344:1:14",343,43,9,4,0,426],["344:4:1:343:43:9",344,1,14,6,0,426],["343:9:1:344:1:14",343,43,9,4,0,427],["344:5:1:343:43:9",344,1,14,6,0,427],["347:22:1:349:33:70",347,1,49,6,0,428],["349:8:1:347:1:49",349,33,70,4,0,428],["347:23:1:349:33:70",347,1,49,6,0,429],["349:10:1:347:1:49",349,33,70,4,0,429],["347:26:1:349:33:23",347,1,25,6,0,430],["349:3:1:347:1:25",349,33,23,4,0,430],["347:27:1:349:33:23",347,1,25,6,0,431],["349:6:1:347:1:25",349,33,23,4,0,431],["347:29:1:351:12:23",347,16,1,2,0,432],["351:4:1:347:16:1",351,12,23,8,0,432],["347:30:1:351:12:23",347,16,1,2,0,433],["351:5:1:347:16:1",351,12,23,8,0,433],["347:98:1:410:33:14",347,1,17,6,0,434],["410:6:1:347:1:17",410,33,14,4,0,434],["347:99:1:410:33:14",347,1,17,6,0,435],["410:7:1:347:1:17",410,33,14,4,0,435],["353:61:1:356:1:16",353,58,26,4,0,436],["356:6:1:353:58:26",356,1,16,6,0,436],["353:62:1:356:1:16",353,58,26,4,0,437],["356:7:1:353:58:26",356,1,16,6,0,437],["356:27:1:360:1:36",356,78,23,4,0,438],["360:14:1:356:78:23",360,1,36,6,0,438],["356:28:1:360:1:36",356,78,23,4,0,439],["360:15:1:356:78:23",360,1,36,6,0,439],["409:30:1:410:33:62",409,1,40,6,0,440],["410:9:1:409:1:40",410,33,62,4,0,440],["409:31:1:410:33:62",409,1,40,6,0,441],["410:10:1:409:1:40",410,33,62,4,0,441],["51:30:15:51:16:15",51,18,12,2,2,442],["51:31:12:51:18:12",51,16,15,2,2,442],["79:6:1:80:15:28",79,16,8,2,0,443],["80:5:1:79:16:8",80,15,28,8,0,443],["79:7:1:80:15:28",79,16,8,2,0,444],["80:6:1:79:16:8",80,15,28,8,0,444],["137:3:1:143:12:8",137,10,31,0,0,445],["143:7:1:137:10:31",143,12,8,0,0,445],["137:4:1:143:12:8",137,10,31,0,0,446],["143:8:1:137:10:31",143,12,8,0,0,446],["3:5:1:4:78:16",3,1,16,0,0,447],["4:11:1:3:1:16",4,78,16,0,0,447],["3:9:1:4:78:16",3,1,16,0,0,448],["4:15:1:3:1:16",4,78,16,0,0,448],["25:8:1:86:1:18",25,28,26,4,0,449],["86:15:1:25:28:26",86,1,18,6,0,449],["25:12:1:86:1:18",25,28,26,4,0,450],["86:19:1:25:28:26",86,1,18,6,0,450],["34:96:1:62:24:30",34,27,28,0,0,451],["62:33:1:34:27:28",62,24,30,8,0,451],["34:113:1:62:24:30",34,27,28,0,0,452],["62:36:1:34:27:28",62,24,30,8,0,452],["37:28:1:64:1:14",37,63,16,0,0,453],["64:5:1:37:63:16",64,1,14,6,0,453],["44:5:1:161:120:1",44,11,23,0,0,454],["161:106:1:44:11:23",161,120,1,0,0,454],["47:6:1:126:1:10",47,21,45,4,0,455],["126:10:1:47:21:45",126,1,10,6,0,455],["86:8:1:93:1:46",86,68,45,4,0,456],["93:3:1:86:68:45",93,1,46,6,0,456],["86:12:1:93:1:46",86,68,45,4,0,457],["93:7:1:86:68:45",93,1,46,6,0,457],["135:27:1:144:28:4",135,1,15,0,0,458],["144:4:1:135:1:15",144,28,4,0,0,458],["331:16:1:332:1:21",331,28,10,4,0,459],["332:7:1:331:28:10",332,1,21,6,0,459],["332:9:1:333:1:10",332,118,22,4,0,460],["333:83:1:332:118:22",333,1,10,6,0,460],["332:12:1:333:1:10",332,118,22,4,0,461],["333:85:1:332:118:22",333,1,10,6,0,461],["336:11:1:337:12:1",336,48,498,8,0,462],["337:8:1:336:48:498",337,12,1,0,0,462],["336:17:1:337:12:1",336,48,498,8,0,463],["337:12:1:336:48:498",337,12,1,0,0,463],["336:26:1:343:19:38",336,50,1,2,0,464],["343:12:1:336:50:1",343,19,38,8,0,464],["339:7:1:342:22:1",339,11,18,8,0,465],["342:11:1:339:11:18",342,22,1,2,0,465],["339:11:1:347:14:88",339,11,1,2,0,466],["347:53:1:339:11:1",347,14,88,8,0,466],["347:24:1:349:33:70",347,1,49,6,0,467],["349:9:1:347:1:49",349,33,70,4,0,467],["353:63:1:356:1:16",353,58,26,4,0,468],["356:8:1:353:58:26",356,1,16,6,0,468]]

    def self.physical_door_groups
        return @physical_door_groups if @physical_door_groups
        buckets = {}
        DOOR_ENDPOINTS.each do |ep|
            parts = ep[0].split(":")
            dest_map = parts[3].to_i
            bucket_key = [ep[1].to_i, dest_map, ep[4].to_i, ep[5].to_i]
            buckets[bucket_key] ||= []
            buckets[bucket_key] << ep
        end
        groups = []
        buckets.each do |bucket_key, endpoints|
            unused = endpoints.clone
            until unused.empty?
                seed_ep = unused.shift
                component = [seed_ep]
                changed = true
                while changed
                    changed = false
                    unused.clone.each do |ep|
                        touching = component.any? do |other|
                            dx = (ep[2].to_i - other[2].to_i).abs
                            dy = (ep[3].to_i - other[3].to_i).abs
                            (dx + dy) <= 1
                        end
                        if touching
                            component << ep
                            unused.delete(ep)
                            changed = true
                        end
                    end
                end
                xs = component.map { |e| e[2].to_i }.sort
                ys = component.map { |e| e[3].to_i }.sort
                groups << {
                    :keys => component.map { |e| e[0] }.uniq,
                    :map => bucket_key[0], :dest_map => bucket_key[1],
                    :x => xs[xs.length / 2], :y => ys[ys.length / 2],
                    :direction => bucket_key[2], :fade => bucket_key[3],
                    :pair_ids => component.map { |e| e[6].to_i }.uniq
                }
            end
        end
        @physical_door_groups = groups
    end

    def self.reversible_group_pairs
        return @reversible_group_pairs if @reversible_group_pairs
        groups = physical_door_groups
        by_pair = {}
        groups.each_with_index do |g, gi|
            g[:pair_ids].each do |pid|
                by_pair[pid] ||= []
                by_pair[pid] << gi
            end
        end
        scores = Hash.new { |h,k| h[k] = Hash.new(0) }
        by_pair.each_value do |ids|
            ids = ids.uniq
            next unless ids.length == 2
            a,b = ids
            scores[a][b] += 1; scores[b][a] += 1
        end
        best = {}
        scores.each do |a, choices|
            ordered = choices.to_a.sort_by { |pair| [-pair[1], pair[0]] }
            next if ordered.empty?
            next if ordered.length > 1 && ordered[0][1] == ordered[1][1]
            best[a] = ordered[0][0]
        end
        pairs = []; used = {}
        best.each do |a,b|
            next unless best[b] == a
            next if used[a] || used[b]
            ga,gb = groups[a],groups[b]
            next unless ga[:map] == gb[:dest_map] && gb[:map] == ga[:dest_map]
            pairs << [a,b]; used[a] = used[b] = true
        end
        @reversible_group_pairs = pairs
    end

    def self.eligible_group_ids(regional)
        groups = physical_door_groups
        ids = []
        reversible_group_pairs.each do |a,b|
            if regional
                next unless region_for_map(groups[a][:map]) == region_for_map(groups[b][:map])
            end
            ids << a << b
        end
        ids.uniq
    end

    def self.shuffle_array(array, key)
        a = array.clone
        state = hash_value(key) & 0x7fffffff
        i = a.length - 1
        while i > 0
            state = (state * 1103515245 + 12345) & 0x7fffffff
            j = state % (i + 1)
            a[i], a[j] = a[j], a[i]
            i -= 1
        end
        a
    end

    def self.pairing_for_ids(ids, key)
        shuffled = shuffle_array(ids, key)
        pairs = []; i = 0
        while i + 1 < shuffled.length
            pairs << [shuffled[i], shuffled[i+1]]
            i += 2
        end
        pairs
    end

    def self.original_pairs_for_ids(ids)
        allowed = {}; ids.each { |id| allowed[id] = true }
        reversible_group_pairs.select { |a,b| allowed[a] && allowed[b] }
    end

    def self.fixed_edges_for(regional)
        edges = {}; ALL_TRANSFER_EDGES.each { |m,ds| edges[m] = ds.clone }
        groups = physical_door_groups
        reversible_group_pairs.each do |a,b|
            if regional
                next unless region_for_map(groups[a][:map]) == region_for_map(groups[b][:map])
            end
            [[a,b],[b,a]].each do |x,y|
                src = groups[x][:map]; dst = groups[y][:map]
                edges[src] = (edges[src] || []).reject { |v| v.to_i == dst.to_i }
            end
        end
        edges
    end

    def self.edges_with_pairs(regional, pairs)
        edges = fixed_edges_for(regional)
        groups = physical_door_groups
        pairs.each do |a,b|
            ma,mb = groups[a][:map],groups[b][:map]
            edges[ma] ||= []; edges[mb] ||= []
            edges[ma] << mb unless edges[ma].include?(mb)
            edges[mb] << ma unless edges[mb].include?(ma)
        end
        edges
    end

    def self.reachable_maps(edges, start_map)
        seen = { start_map.to_i => true }; queue = [start_map.to_i]
        until queue.empty?
            m = queue.shift
            (edges[m] || []).each do |dst|
                dst = dst.to_i
                next if seen[dst]
                seen[dst] = true; queue << dst
            end
        end
        seen
    end

    def self.safe_pairs?(regional, pairs)
        seen = reachable_maps(edges_with_pairs(regional, pairs), CRASH_CHAMBER_MAP_ID)
        VANILLA_REACHABLE_MAPS.all? { |m| seen[m.to_i] }
    end

    def self.safe_shuffled_pairs(regional)
        groups = physical_door_groups
        ids = eligible_group_ids(regional)
        pairs = original_pairs_for_ids(ids)
        return pairs if pairs.length < 2

        pair_buckets = {}
        pairs.each_with_index do |pair, idx|
            if regional
                r = region_for_map(groups[pair[0]][:map])
                pair_buckets[r] ||= []
                pair_buckets[r] << idx
            else
                pair_buckets[0] ||= []
                pair_buckets[0] << idx
            end
        end

        state = hash_value(regional ? "safe_swap_regional" : "safe_swap_global") & 0x7fffffff
        attempts_per_pair = 36
        total_attempts = [pairs.length * attempts_per_pair, 300].max

        total_attempts.times do
            buckets = pair_buckets.keys.select { |k| pair_buckets[k].length >= 2 }
            break if buckets.empty?
            state = (state * 1103515245 + 12345) & 0x7fffffff
            bucket = buckets[state % buckets.length]
            indices = pair_buckets[bucket]

            state = (state * 1103515245 + 12345) & 0x7fffffff
            i = indices[state % indices.length]
            state = (state * 1103515245 + 12345) & 0x7fffffff
            j = indices[state % indices.length]
            next if i == j

            a,b = pairs[i]
            c,d = pairs[j]
            state = (state * 1103515245 + 12345) & 0x7fffffff
            if (state & 1) == 0
                p1 = [a,c]; p2 = [b,d]
            else
                p1 = [a,d]; p2 = [b,c]
            end
            next if p1[0] == p1[1] || p2[0] == p2[1]

            candidate = pairs.clone
            candidate[i] = p1
            candidate[j] = p2
            if safe_pairs?(regional, candidate)
                pairs = candidate
            end
        end

        pairs
    end

    def self.build_pairs(regional)
        safe_shuffled_pairs(regional)
    end

    def self.door_map
        return @door_map if @door_map
        @door_map = {}; groups = physical_door_groups
        build_pairs(regional_mode?).each do |a,b|
            ga,gb = groups[a],groups[b]
            dest_b = [gb[:map], gb[:x], gb[:y], gb[:direction], gb[:fade]]
            dest_a = [ga[:map], ga[:x], ga[:y], ga[:direction], ga[:fade]]
            ga[:keys].each { |key| @door_map[key] = dest_b }
            gb[:keys].each { |key| @door_map[key] = dest_a }
        end
        @door_map
    end

    def self.shuffled_destination(interpreter, params)
        door_map[transfer_key(interpreter, params)]
    end
    def self.prewarm_door_map
        return if @door_map_prewarmed
        @door_map_prewarmed = true
        begin
            door_map if enabled?("room_transition_randomization")
        rescue => e
            puts "[Archipelago_Combined] Door map prewarm failed: #{e.message}"
        end
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    AP_INTERCEPTION_EXCLUDED_EVENTS = {
        [101, 5] => true,  # LD weapon upgrade NPC
        [51, 95] => true,  # CC Cheshire Cat's Gift NPC -- whichever gift is chosen must always grant vanilla, never intercepted as an AP check (the only AP-tracked gift option, Ring of Life, already has its own real location elsewhere)
    }

    def self.excluded_event?(interpreter)
        key = [map_id(interpreter), interpreter.instance_variable_get(:@event_id)]
        AP_INTERCEPTION_EXCLUDED_EVENTS.key?(key)
    end

    #--------------------------------------------------------------------
    #----------------------------------------------------------------------
    AP_PROTECTED_FROM_REMOVAL = {
        [101, 11] => ["Train Ticket", "Gate Pass", "Edith's Ring",
                       "Silver Ring of Avarice", "Golden Ring of Avarice",
                       "Leaf's Ring", "Drink Me", "Blackwell's Letter"],
        # Opening sequence (map 110, event 8) strips the player's inventory,
        # including Leaf's Ring when it was received from Archipelago.
        [110, 8] => ["Leaf's Ring"],
    }

    def self.protected_from_removal?(interpreter, kind, id)
        key = [map_id(interpreter), interpreter.instance_variable_get(:@event_id)]
        names = AP_PROTECTED_FROM_REMOVAL[key]
        return false unless names
        names.include?(display_name(kind, id))
    end

    #--------------------------------------------------------------------
    #----------------------------------------------------------------------
    AP_FORCE_NOT_OWNED_BRANCH = {
        [169, 8] => [["armor", "Prickett's Ring", "QL: Prickett's Ring"]],  # Prickett
        [101, 7] => [["armor", "Tyrant Ring", "LD: Tyrant Ring"]],  # Library Dream difficulty/death-count event
    }

    def self.force_not_owned_branch?(interpreter, kind, id)
        key = [map_id(interpreter), interpreter.instance_variable_get(:@event_id)]
        entries = AP_FORCE_NOT_OWNED_BRANCH[key]
        return nil unless entries
        name = display_name(kind, id)
        entry = entries.find { |k, n, _| k == kind.to_s && n == name }
        return nil unless entry
        already_sent = defined?($ap_checked_locations) && $ap_checked_locations && $ap_checked_locations[entry[2]]
        already_sent ? :owned : :not_owned
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    MIST_FOG_WALL_TRIGGERS = {
        [52, 22] => 1101,
        [181, 6] => 1109,
        [58, 8] => 1104, [58, 9] => 1104, [58, 10] => 1104,
        [58, 11] => 1104, [58, 12] => 1104, [58, 13] => 1104,
        [33, 72] => 1105,
        [65, 60] => 1106,
        [85, 2] => 1107,
        [73, 14] => 1103,
        [79, 14] => 1118, [79, 15] => 1118, [79, 16] => 1118,
        [93, 13] => 1112,
        [105, 16] => 1111,
        [108, 9] => 1116, [108, 10] => 1116, [108, 11] => 1116,
        [143, 43] => 1117, [143, 44] => 1117, [143, 42] => 1117,
        [153, 18] => 1110,
        [149, 6] => 1113,
        [158, 9] => 1114,
        [43, 9] => 1115,
        [170, 16] => 1120,
        [40, 11] => 1108,
        [83, 30] => 1119,
        [141, 8] => 1121,
        [127, 28] => 1102, [127, 29] => 1102,
        [328, 23] => 1122,
        [329, 110] => 1123,
        [344, 8] => 1124,
        [350, 4] => 1125,
        [351, 13] => 1126,
        [109, 8] => 1127,
    }

    def self.mist_fog_wall_switch(map_id, event_id)
        MIST_FOG_WALL_TRIGGERS[[map_id, event_id]]
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    MIST_FOG_WALL_ALT_BYPASS_SWITCH = {
        [127, 28] => 72,
        [127, 29] => 72,
    }

    def self.mist_fog_wall_alt_bypass_switch(map_id, event_id)
        MIST_FOG_WALL_ALT_BYPASS_SWITCH[[map_id, event_id]]
    end

    BOSS_ARENA_BLOCKED_EVENTS = {
        127 => [17, 21, 23, 24, 25, 26, 27],
    }
    BOSS_ARENA_REQUIRED_SWITCH = 1102
    BOSS_ARENA_WEST_EXIT = [127, 1, 14, 6]
    BOSS_ARENA_EAST_EXIT = [127, 40, 14, 4]
    BOSS_ARENA_SPLIT_X = 26
    BOSS_ARENA_BLOCKED_MESSAGE = "The fog is too dense here. Something keeps you from going further."
    $ap_pending_fog_return = nil

    def self.boss_arena_blocked?(map_id, event_id)
        ids = BOSS_ARENA_BLOCKED_EVENTS[map_id.to_i]
        return false unless ids && ids.include?(event_id)
        return false unless defined?($game_switches) && $game_switches
        !$game_switches[BOSS_ARENA_REQUIRED_SWITCH]
    end

    def self.boss_arena_exit_for(player_x)
        player_x.to_i <= BOSS_ARENA_SPLIT_X ? BOSS_ARENA_WEST_EXIT : BOSS_ARENA_EAST_EXIT
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    MIST_FOG_WALL_INTERACT_TRIGGERS = {
        [52, 22] => ['Mist Crash Chamber', 'CC: Mist Crash Chamber'],
        [181, 6] => ['Mist Library Dream', 'LD: Mist Library Dream'],
        [58, 8] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [58, 9] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [58, 10] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [58, 11] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [58, 12] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [58, 13] => ['Mist Dodgson Bridge', 'LT: Mist Dodgson Bridge'],
        [33, 72] => ['Mist Liddell Cemetary', 'LC: Mist Liddell Cemetary'],
        [65, 60] => ['Mist Pond of Bloody Tears', 'PoBT: Mist Pond of Bloody Tears'],
        [85, 2] => ['Mist Mental Ward', 'MW: Mist Mental Ward'],
        [73, 14] => ['Mist Spore Forest', 'SF: Mist Spore Forest'],
        [79, 14] => ["Mist Duchess' Mansion", "DM: Mist Duchess' Mansion"],
        [79, 15] => ["Mist Duchess' Mansion", "DM: Mist Duchess' Mansion"],
        [79, 16] => ["Mist Duchess' Mansion", "DM: Mist Duchess' Mansion"],
        [93, 13] => ['Mist Billingsgate Fish Market', 'BFM: Mist Billingsgate Fish Market'],
        [105, 16] => ['Mist Slaughterhouse', 'SH: Mist Slaughterhouse'],
        [108, 9] => ['Mist Riverside', 'CR: Mist Riverside'],
        [108, 10] => ['Mist Riverside', 'CR: Mist Riverside'],
        [108, 11] => ['Mist Riverside', 'CR: Mist Riverside'],
        [143, 43] => ['Mist Red Castle Frissel', 'RCF: Mist Red Castle Frissel'],
        [143, 44] => ['Mist Red Castle Frissel', 'RCF: Mist Red Castle Frissel'],
        [143, 42] => ['Mist Red Castle Frissel', 'RCF: Mist Red Castle Frissel'],
        [153, 18] => ['Mist Upper Lutwidge Town', 'ULT: Mist Upper Lutwidge Town'],
        [149, 6] => ['Mist Ox Ward University', 'OWU: Mist Ox Ward University'],
        [158, 9] => ['Mist Sick Clock Tower', 'SCT: Mist Sick Clock Tower'],
        [43, 9] => ["Mist Jubjub's Nest", "SCT: Mist Jubjub's Nest"],
        [170, 16] => ['Mist Queensland', 'QL: Mist Queensland'],
        [40, 11] => ['Mist Mushroom Village', 'MV: Mist Mushroom Village'],
        [83, 30] => ['Mist Infinite Food', 'IF: Mist Infinite Food'],
        [141, 8] => ['Mist Deep Sea', 'DS: Mist Deep Sea'],
        [127, 28] => ['Mist Fuming Forest', 'FF: Mist Fuming Forest'],
        [127, 29] => ['Mist Fuming Forest', 'FF: Mist Fuming Forest'],
        [328, 23] => ['Mist Crimean Nursing Graveyard', 'CNG: Mist Crimean Nursing Graveyard'],
        [329, 110] => ['Mist Florence Arena', 'CNG: Mist Florence Arena'],
        [344, 8] => ['Mist Windless Valley', 'WV: Mist Windless Valley'],
        [350, 4] => ['Mist Black Knight Arena', 'WCT: Mist Black Knight Arena'],
        [351, 13] => ['Mist White Castletown', 'WCT: Mist White Castletown'],
        [109, 8] => ["Mist Jabberwock's Lair", "FF: Mist Jabberwock's Lair"],
    }

    def self.check_mist_fog_wall_interact_trigger(map_id, event_id)
        key = [map_id, event_id]
        return unless MIST_FOG_WALL_INTERACT_TRIGGERS.key?(key)
        item_name, location_name = MIST_FOG_WALL_INTERACT_TRIGGERS[key]
        ArchipelagoLocations.send_check(location_name)
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    ELEVATOR_INTERACT_TRIGGERS = {
        [129, 3] => 'FF: Elevator to BFM',
        [129, 4] => 'FF: Elevator to BFM',
    }

    def self.check_elevator_interact_trigger(map_id, event_id)
        location_name = ELEVATOR_INTERACT_TRIGGERS[[map_id, event_id]]
        return unless location_name
        ArchipelagoLocations.send_check(location_name)
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    COVENANT_NPC_TRIGGERS = {
        [101, 9] => 1150,   # Node
        [62, 84] => 1151,   # Bill
        [37, 53] => 1152,   # Dodo
        [22, 3] => 1153,    # Tweedledee
        [22, 4] => 1154,    # Tweedledum
        [74, 6] => 1155,    # Shisha
        [27, 3] => 1157,    # Mock Turtle
        [125, 10] => 1158,  # Walrus
        [137, 7] => 1159,   # Queen of Hearts
        [156, 25] => 1160,  # Hatta
        [45, 12] => 1161,   # Maid Victoria
        [169, 8] => 1162,   # Best Girl Pricket
        [197, 4] => 1163,   # Kuti
        [133, 5] => 1164,   # Bandersnatch
        [340, 7] => 1165,   # Sho
    }
    COVENANT_BLOCKED_MESSAGE = "She thinks you are too ugly to speak with right now."

    def self.covenant_npc_switch(map_id, event_id)
        COVENANT_NPC_TRIGGERS[[map_id, event_id]]
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    COVENANT_NPC_INTERACT_TRIGGERS = {
        [101, 9] => ['Covenant: Node', 'LD: Covenant: Node'],
        [62, 84] => ['Covenant: Bill', 'RGC: Covenant: Bill'],
        [37, 53] => ['Covenant: Dodo', 'PoBT: Covenant: Dodo'],
        [22, 3] => ['Covenant: Tweedledee & Tweedledum', 'MW: Covenant: Tweedledee & Tweedledum'],
        [22, 4] => ['Covenant: Tweedledee & Tweedledum', 'MW: Covenant: Tweedledee & Tweedledum'],
        [74, 6] => ['Covenant: Shisha', 'SF: Covenant: Shisha'],
        [27, 3] => ['Covenant: Mock Turtle', 'BoG: Covenant: Mock Turtle'],
        [125, 10] => ['Covenant: Walrus', "ORS: Covenant: Walrus"],
        [137, 7] => ['Covenant: Queen of Hearts', 'RCF: Covenant: Queen of Hearts'],
        [156, 25] => ['Covenant: Hatta', 'ETP: Covenant: Hatta'],
        [45, 12] => ['Covenant: Maid Victoria', 'ASH: Covenant: Maid Victoria'],
        [169, 8] => ['Covenant: Best Girl Prickett', 'QL: Covenant: Best Girl Prickett'],
        [197, 4] => ['Covenant: Kuti', 'DS: Covenant: Kuti'],
        [133, 5] => ['Covenant: Bandersnatch', 'FF: Covenant: Bandersnatch'],
        [340, 7] => ['Covenant: Sho', 'WV: Covenant: Sho'],
    }

    def self.check_covenant_npc_interact_trigger(map_id, event_id)
        key = [map_id, event_id]
        return unless COVENANT_NPC_INTERACT_TRIGGERS.key?(key)
        item_name, location_name = COVENANT_NPC_INTERACT_TRIGGERS[key]
        ArchipelagoLocations.send_check(location_name)
    end

    BOSS_ARENA_MAP_IDS = [
        58,   # Dodgson Bridge
        52,   # CC
        181,  # LD
        65,   # PoBT
        85,   # MW
        93,   # BFM
        105,  # SH
        108,  # Riverside
        180,  # Jabberwock's Lair
        137,  # RCF
        153,  # ULT
        158,  # SCT
        43,   # Jubjub's Nest
        170,  # QL
        40,   # MV
        83,   # IF
        141,  # DS
        127,  # FF
        328,  # Crimean Nursing Graveyard
        329,  # Florence's Arena
        344,  # Windless Valley
        350,  # Black Knight's Arena
        351,  # Unicorn/Lion White Castletown
        73,   # SF
        80,   # DM
        149,  # OWU
    ]

    LOCKED_DOOR_TRANSFER_TRIGGERS = {
        [51, 3] => {location: "CC: Entered Rabbit Hole", requires_switch: nil},
        [9, 11] => {location: "OWU: Through Oxward Gate", requires_switch: 390},
    }

    def self.check_locked_door_transfer_trigger(interpreter)
        key = [map_id(interpreter), interpreter.instance_variable_get(:@event_id)]
        entry = LOCKED_DOOR_TRANSFER_TRIGGERS[key]
        return unless entry
        return if entry[:requires_switch] && !(defined?($game_switches) && $game_switches && $game_switches[entry[:requires_switch]])
        ArchipelagoLocations.send_check(entry[:location])
    end

    LOCKED_DOOR_SELFSWITCH_TRIGGERS = {
        [6, 3, "A"] => {location: "LT: Door to PoF", requires_switch: nil},
        [65, 4, "A"] => {location: "PoBT: Door to Elizabeth", requires_switch: nil},
        [31, 83, "A"] => {location: "CR: Alice Flame", requires_switch: nil},
        [26, 30, "A"] => {location: "BoG: Alice Flame", requires_switch: nil},
        [134, 27, "A"] => {location: "RCF: Alice Flame", requires_switch: nil},
        [155, 77, "A"] => {location: "OWU: Alice Flame", requires_switch: nil},
        [156, 44, "A"] => {location: "ETP: Alice Flame", requires_switch: nil},
        [174, 6, "A"] => {location: "QL: Alice Flame", requires_switch: nil},
    }

    def self.check_locked_door_selfswitch_trigger(interpreter, self_switch_ch)
        key = [map_id(interpreter), interpreter.instance_variable_get(:@event_id), self_switch_ch]
        entry = LOCKED_DOOR_SELFSWITCH_TRIGGERS[key]
        return unless entry
        return if entry[:requires_switch] && !(defined?($game_switches) && $game_switches && $game_switches[entry[:requires_switch]])
        ArchipelagoLocations.send_check(entry[:location])
    end

    WHALE_CROSSING_MAP = 11
    WHALE_CROSSING_X = 39..40
    WHALE_CROSSING_MAX_Y = 24
    WHALE_CROSSING_LOCATION = "SG: Past the Whale"

    def self.check_whale_crossing
        return if $ap_vanilla
        return unless defined?($game_map) && $game_map && $game_map.map_id == WHALE_CROSSING_MAP
        return unless defined?($game_player) && $game_player
        return if $ap_checked_locations && $ap_checked_locations[WHALE_CROSSING_LOCATION]
        return unless WHALE_CROSSING_X.include?($game_player.x) && $game_player.y <= WHALE_CROSSING_MAX_Y
        ArchipelagoLocations.send_check(WHALE_CROSSING_LOCATION)
    end

    def self.check_locked_variable_trigger(variable_id, threshold, location_name)
        return unless defined?($game_variables) && $game_variables && $game_variables[variable_id].to_i >= threshold
        ArchipelagoLocations.send_check(location_name)
    end

    #--------------------------------------------------------------------
    # ** Boss soul grants via battle victory
    #----------------------------------------------------------------------
    BOSS_SOUL_TROOP_TRIGGERS = {
        291 => [["Arbiter's Scythe", "ASH: Arbiter's Scythe"], ['Defeated Hein', 'ASH: Defeated Hein']],
        30 => [['Fairy Tale Scrap Two', 'LT: Fairy Tale Scrap Two']],
        31 => [['Fairy Tale Scrap One', 'ULT: Fairy Tale Scrap One']],
        32 => [['Fairy Tale Scrap Three', 'LT: Fairy Tale Scrap Three']],
        174 => [['Soul of the Head-Hunting Beast', 'CC: Soul of the Head-Hunting Beast']],
        175 => [['Soul of Distraction', 'LT: Soul of Distraction']],
        178 => [['Soul of the Pregnant Cake', 'IF: Soul of the Pregnant Cake']],
        179 => [['Soul of the Bellcaller', 'BFM: Soul of the Bellcaller']],
        180 => [['Soul of the Butcher', 'SH: Soul of the Butcher']],
        181 => [['Soul of the Gray Eagle', 'MW: Soul of the Gray Eagle'], ["Edith's Ring", "MW: Edith's Ring"]],
        182 => [['Soul of Conceit', 'CR: Soul of Conceit']],
        183 => [['Soul of Jack', 'ULT: Soul of Jack']],
        185 => [['Soul of the Dean', 'OWU: Soul of the Dean']],
        186 => [
            ['Soul of the Knight of Hearts', 'RCF: Soul of the Knight of Hearts'],
            ['Soul of the Knight of Spades', 'RCF: Soul of the Knight of Spades'],
            ['Soul of the Knight of Clubs', 'RCF: Soul of the Knight of Clubs'],
        ],
        187 => [['Soul of the Bright Star', 'SCT: Soul of the Bright Star']],
        192 => [['Soul of the Old Knight', 'SF: Soul of the Old Knight'], ['Great Sword', 'SF: Great Sword']],
        195 => [["Soul of the Giant's Home", "MV: Soul of the Giant's Home"]],
        214 => [['Soul of the Slave Emperor', 'QL: Soul of the Slave Emperor']],
        218 => [['Soul of the Jubjub', 'SCT: Soul of the Jubjub'], ['Gear of Madness', 'SCT: Gear of Madness']],
        220 => [['Soul of the Jabberwock', 'CR: Soul of the Jabberwock']],
        373 => [['Soul of the Jabberwock', 'CR: Soul of the Jabberwock']],
        222 => [['Soul of Queen of Torture Tools', 'PoBT: Soul of Queen of Torture Tools'], ['Sorcery [Meteor Shower]', 'PoBT: Sorcery [Meteor Shower]']],
        216 => [['Soul of the Bandersnatch', 'FF: Soul of the Bandersnatch']],
        331 => [["Soul of the God's Odd Fish", "SG: Soul of the God's Odd Fish"]],
        341 => [['Soul of the Deep Sea Knight', 'DS: Soul of the Deep Sea Knight']],
        544 => [["Soul of the Winterbell's Wind", "WCT: Soul of the Winterbell's Wind"]],
        568 => [['Soul of the Wet Nurses', 'CNG: Soul of the Wet Nurses']],
        569 => [['Soul of Florence', 'CNG: Soul of Florence']],
        614 => [['Soul of the White Unicorn', 'WCT: Soul of the White Unicorn']],
        616 => [['Soul of the White Lion', 'WCT: Soul of the White Lion']],
        71 => [['Bloodbite Ring', 'PoBT: Bloodbite Ring']],  # Sadistic Mistress Brownrigg
        60 => [["Sorcerer's Staff", "RGC: Sorcerer's Staff"]],  # Cotton the Witch
        91 => [['Ring of Rebellion', "DM: Ring of Rebellion"]],  # Monster Butler Archibald
        115 => [['Empty Ring', 'BFM: Empty Ring']],  # Hollow Soldier Christie
        126 => [["Resurrectionist's Ring", "SH: Resurrectionist's Ring"]],  # Corpse Thief Hare
        127 => [["Knight's Ring", "SH: Knight's Ring"]],  # Fleeing Knight Jim
        128 => [["Shoeshiner's Ring", "BFM: Shoeshiner's Ring"]],
        159 => [['Sorcery [Requiem]', 'ORS: Sorcery [Requiem]']],
        139 => [['Ring of Goddess', 'CR: Ring of Goddess']],  # Wainwright the Sinful
        152 => [['Dusk Crown Ring', 'MW: Dusk Crown Ring']],  # Dark Doctor Harold
        171 => [["Barber's Ring", "ULT: Barber's Ring"]],  # Barber Todd
        225 => [['Fairy Tale [Bluebeard]', 'PoBT: Fairy Tale [Bluebeard]']],  # Bluebeard
        226 => [['Fairy Tale [Rascal]', 'LD: Fairy Tale [Rascal]']],  # Farthest Beast Rascal
        228 => [['Fairy Tale [The Crab and The Monkey]', 'BFM: Fairy Tale [The Crab and The Monkey]']],  # The Great Monkey-Killing Crab
        229 => [['Fairy Tale [Boy Who Cried Wolf]', 'ULT: Fairy Tale [Boy Who Cried Wolf]']],  # Boy Who Cried Wolf
        230 => [['Fairy Tale [The Dog and The Shadow]', 'CR: Fairy Tale [The Dog and The Shadow]']],  # Greedy Dog
        231 => [['Fairy Tale [The Gigantic Turnip]', 'NF: Fairy Tale [The Gigantic Turnip]']],  # The Gigantic Turnip
        232 => [['Fairy Tale [Mt. Kachi Kachi]', 'FF: Fairy Tale [Mt. Kachi Kachi]']],  # Tanuki of the Crackling Mountain
        233 => [['Fairy Tale [Pooh Bear]', 'QL: Fairy Tale [Pooh Bear]']],  # Winnie the Pooh
        268 => [['Red Shield', 'RCF: Red Shield']],  # Franklin Bollvolt I
        269 => [["Champion's Ring", "RCF: Champion's Ring"]],  # Fist Duelist Byron
        271 => [['Sloppy', 'SH: Sloppy'], ['Squishy', 'SH: Squishy']],  # Acid Practitioner Haigh -- grants both
        272 => [['Poisonbite Ring', 'IF: Poisonbite Ring']],  # Teacup Poisoner Graham
        295 => [['Ring of the Clown Murderer', 'QL: Ring of the Clown Murderer']],  # Killer Clown Gacy
        342 => [["Blackbeard's Ring", "DS: Blackbeard's Ring"]],  # Blackbeard Edward
        343 => [['Pirate Handgun', 'ORS: Pirate Handgun']],  # Captain Kid
        370 => [['Ring of My Struggle', 'SH: Ring of My Struggle']],  # Repulsive Hindley
        567 => [['Two-Faced Buckler', 'CNG: Two-Faced Buckler']],  # Mad Devil Hyde
        35 => [["Angel's Ring", "LT: Angel's Ring"]],  # Angel Manufacturer Amelia
        29 => [['Ring of Fear', 'LT: Ring of Fear']],  # Frederick of Fear
        116 => [["Cannibal's Shield", "BoG: Cannibal's Shield"]],  # Cannibal Sawney Bean
        210 => [['Fairy Tale [The Fox and The Grapes]', 'GotH: Fairy Tale [The Fox and The Grapes]']],  # Grape Guardbeast
        5 => [['Butcher Greataxe', 'RH: Butcher Greataxe']],  # Ketch the Executioner
        270 => [['Fairy Tale [Wolf and ××× Young Goats]', 'LC: Fairy Tale [Wolf and ××× Young Goats]']],  # The Seven Little Goats
    }

    def self.grant_boss_souls_for_troop(troop_id)
        pairs = BOSS_SOUL_TROOP_TRIGGERS[troop_id]
        return unless pairs
        pairs.each { |item_name, location_name| ArchipelagoLocations.send_check(location_name) }
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    EXCLUDED_SHOP_TRIGGERS = {
        [152, 35] => true,
    }

    def self.shop_excluded?(map_id, event_id)
        EXCLUDED_SHOP_TRIGGERS[[map_id, event_id]] == true
    end

    def self.shop_replacement_pool
        return @shop_replacement_pool if @shop_replacement_pool
        @shop_replacement_pool = {0 => [], 1 => [], 2 => []}
        [[$data_items, 0, "item"], [$data_weapons, 1, "weapon"], [$data_armors, 2, "armor"]].each do |data, type_code, kind|
            next unless data
            data.each_with_index do |obj, id|
                next if id == 0 || obj.nil?
                next if obj.name.to_s.strip.empty?  # skip blank/ghost database entries
                next if excluded_by_name?(kind, id)
                next if has_ap_location?(kind, id)
                @shop_replacement_pool[type_code] << [type_code, id]
            end
        end
        @shop_replacement_pool
    end

    def self.shop_entry_original_price(entry)
        type_code, item_id, price_type, price = entry
        return price if price_type == 1
        data = case type_code
               when 0 then $data_items[item_id]
               when 1 then $data_weapons[item_id]
               when 2 then $data_armors[item_id]
               end
        data ? data.price : 0
    end

    SHOP_ENTRY_PROTECTED = {
        [101, 5] => ["Master Key"],
    }

    def self.shop_entry_protected?(entry)
        protected_names = SHOP_ENTRY_PROTECTED[[$ap_current_shop_map_id, $ap_current_shop_event_id]]
        return false unless protected_names
        type_code, item_id = entry[0], entry[1]
        kind = case type_code
               when 0 then "item"
               when 1 then "weapon"
               when 2 then "armor"
               end
        protected_names.include?(display_name(kind, item_id))
    end

    WEAPON_UPGRADE_CHAINS = {
        101 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        102 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        103 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        104 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        105 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        106 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        107 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        108 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        109 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        110 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        111 => [102, 103, 104, 105, 106, 107, 108, 109, 110, 111],
        112 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        113 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        114 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        115 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        116 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        117 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        118 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        119 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        120 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        121 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        122 => [113, 114, 115, 116, 117, 118, 119, 120, 121, 122],
        123 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        124 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        125 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        126 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        127 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        128 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        129 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        130 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        131 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        132 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        133 => [124, 125, 126, 127, 128, 129, 130, 131, 132, 133],
        134 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        135 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        136 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        137 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        138 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        139 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        140 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        141 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        142 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        143 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        144 => [135, 136, 137, 138, 139, 140, 141, 142, 143, 144],
        145 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        146 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        147 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        148 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        149 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        150 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        151 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        152 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        153 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        154 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        155 => [146, 147, 148, 149, 150, 151, 152, 153, 154, 155],
        156 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        157 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        158 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        159 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        160 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        161 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        162 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        163 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        164 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        165 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        166 => [157, 158, 159, 160, 161, 162, 163, 164, 165, 166],
        167 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        168 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        169 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        170 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        171 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        172 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        173 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        174 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        175 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        176 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        177 => [168, 169, 170, 171, 172, 173, 174, 175, 176, 177],
        178 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        179 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        180 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        181 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        182 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        183 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        184 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        185 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        186 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        187 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        188 => [179, 180, 181, 182, 183, 184, 185, 186, 187, 188],
        189 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        190 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        191 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        192 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        193 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        194 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        195 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        196 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        197 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        198 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        199 => [190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
        200 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        201 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        202 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        203 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        204 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        205 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        206 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        207 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        208 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        209 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        210 => [201, 202, 203, 204, 205, 206, 207, 208, 209, 210],
        211 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        212 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        213 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        214 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        215 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        216 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        217 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        218 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        219 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        220 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        221 => [212, 213, 214, 215, 216, 217, 218, 219, 220, 221],
        222 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        223 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        224 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        225 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        226 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        227 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        228 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        229 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        230 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        231 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        232 => [223, 224, 225, 226, 227, 228, 229, 230, 231, 232],
        233 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        234 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        235 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        236 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        237 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        238 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        239 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        240 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        241 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        242 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        243 => [234, 235, 236, 237, 238, 239, 240, 241, 242, 243],
        244 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        245 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        246 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        247 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        248 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        249 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        250 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        251 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        252 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        253 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        254 => [245, 246, 247, 248, 249, 250, 251, 252, 253, 254],
        255 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        256 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        257 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        258 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        259 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        260 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        261 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        262 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        263 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        264 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        265 => [256, 257, 258, 259, 260, 261, 262, 263, 264, 265],
        266 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        267 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        268 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        269 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        270 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        271 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        272 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        273 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        274 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        275 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        276 => [267, 268, 269, 270, 271, 272, 273, 274, 275, 276],
        277 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        278 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        279 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        280 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        281 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        282 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        283 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        284 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        285 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        286 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        287 => [278, 279, 280, 281, 282, 283, 284, 285, 286, 287],
        288 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        289 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        290 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        291 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        292 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        293 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        294 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        295 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        296 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        297 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        298 => [289, 290, 291, 292, 293, 294, 295, 296, 297, 298],
        299 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        300 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        301 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        302 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        303 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        304 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        305 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        306 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        307 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        308 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        309 => [300, 301, 302, 303, 304, 305, 306, 307, 308, 309],
        311 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        312 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        313 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        314 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        315 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        316 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        317 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        318 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        319 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        320 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        321 => [312, 313, 314, 315, 316, 317, 318, 319, 320, 321],
        355 => [356, 357, 358, 359, 360],
        356 => [356, 357, 358, 359, 360],
        357 => [356, 357, 358, 359, 360],
        358 => [356, 357, 358, 359, 360],
        359 => [356, 357, 358, 359, 360],
        360 => [356, 357, 358, 359, 360],
        361 => [362, 363, 364, 365, 366],
        362 => [362, 363, 364, 365, 366],
        363 => [362, 363, 364, 365, 366],
        364 => [362, 363, 364, 365, 366],
        365 => [362, 363, 364, 365, 366],
        366 => [362, 363, 364, 365, 366],
        367 => [368, 369, 370, 371, 372],
        368 => [368, 369, 370, 371, 372],
        369 => [368, 369, 370, 371, 372],
        370 => [368, 369, 370, 371, 372],
        371 => [368, 369, 370, 371, 372],
        372 => [368, 369, 370, 371, 372],
        373 => [374, 375, 376, 377, 378],
        374 => [374, 375, 376, 377, 378],
        375 => [374, 375, 376, 377, 378],
        376 => [374, 375, 376, 377, 378],
        377 => [374, 375, 376, 377, 378],
        378 => [374, 375, 376, 377, 378],
        379 => [380, 381, 382, 383, 384],
        380 => [380, 381, 382, 383, 384],
        381 => [380, 381, 382, 383, 384],
        382 => [380, 381, 382, 383, 384],
        383 => [380, 381, 382, 383, 384],
        384 => [380, 381, 382, 383, 384],
        385 => [386, 387, 388, 389, 390],
        386 => [386, 387, 388, 389, 390],
        387 => [386, 387, 388, 389, 390],
        388 => [386, 387, 388, 389, 390],
        389 => [386, 387, 388, 389, 390],
        390 => [386, 387, 388, 389, 390],
        391 => [392, 393, 394, 395, 396],
        392 => [392, 393, 394, 395, 396],
        393 => [392, 393, 394, 395, 396],
        394 => [392, 393, 394, 395, 396],
        395 => [392, 393, 394, 395, 396],
        396 => [392, 393, 394, 395, 396],
        397 => [398, 399, 400, 401, 402],
        398 => [398, 399, 400, 401, 402],
        399 => [398, 399, 400, 401, 402],
        400 => [398, 399, 400, 401, 402],
        401 => [398, 399, 400, 401, 402],
        402 => [398, 399, 400, 401, 402],
        403 => [404, 405, 406, 407, 408],
        404 => [404, 405, 406, 407, 408],
        405 => [404, 405, 406, 407, 408],
        406 => [404, 405, 406, 407, 408],
        407 => [404, 405, 406, 407, 408],
        408 => [404, 405, 406, 407, 408],
        409 => [410, 411, 412, 413, 414],
        410 => [410, 411, 412, 413, 414],
        411 => [410, 411, 412, 413, 414],
        412 => [410, 411, 412, 413, 414],
        413 => [410, 411, 412, 413, 414],
        414 => [410, 411, 412, 413, 414],
        415 => [416, 417, 418, 419, 420],
        416 => [416, 417, 418, 419, 420],
        417 => [416, 417, 418, 419, 420],
        418 => [416, 417, 418, 419, 420],
        419 => [416, 417, 418, 419, 420],
        420 => [416, 417, 418, 419, 420],
        421 => [422, 423, 424, 425, 426],
        422 => [422, 423, 424, 425, 426],
        423 => [422, 423, 424, 425, 426],
        424 => [422, 423, 424, 425, 426],
        425 => [422, 423, 424, 425, 426],
        426 => [422, 423, 424, 425, 426],
        427 => [428, 429, 430, 431, 432],
        428 => [428, 429, 430, 431, 432],
        429 => [428, 429, 430, 431, 432],
        430 => [428, 429, 430, 431, 432],
        431 => [428, 429, 430, 431, 432],
        432 => [428, 429, 430, 431, 432],
        433 => [434, 435, 436, 437, 438],
        434 => [434, 435, 436, 437, 438],
        435 => [434, 435, 436, 437, 438],
        436 => [434, 435, 436, 437, 438],
        437 => [434, 435, 436, 437, 438],
        438 => [434, 435, 436, 437, 438],
        439 => [440, 441, 442, 443, 444],
        440 => [440, 441, 442, 443, 444],
        441 => [440, 441, 442, 443, 444],
        442 => [440, 441, 442, 443, 444],
        443 => [440, 441, 442, 443, 444],
        444 => [440, 441, 442, 443, 444],
        445 => [446, 447, 448, 449, 450],
        446 => [446, 447, 448, 449, 450],
        447 => [446, 447, 448, 449, 450],
        448 => [446, 447, 448, 449, 450],
        449 => [446, 447, 448, 449, 450],
        450 => [446, 447, 448, 449, 450],
        451 => [452, 453, 454, 455, 456],
        452 => [452, 453, 454, 455, 456],
        453 => [452, 453, 454, 455, 456],
        454 => [452, 453, 454, 455, 456],
        455 => [452, 453, 454, 455, 456],
        456 => [452, 453, 454, 455, 456],
        457 => [458, 459, 460, 461, 462],
        458 => [458, 459, 460, 461, 462],
        459 => [458, 459, 460, 461, 462],
        460 => [458, 459, 460, 461, 462],
        461 => [458, 459, 460, 461, 462],
        462 => [458, 459, 460, 461, 462],
        463 => [464, 465, 466, 467, 468],
        464 => [464, 465, 466, 467, 468],
        465 => [464, 465, 466, 467, 468],
        466 => [464, 465, 466, 467, 468],
        467 => [464, 465, 466, 467, 468],
        468 => [464, 465, 466, 467, 468],
        469 => [470, 471, 472, 473, 474],
        470 => [470, 471, 472, 473, 474],
        471 => [470, 471, 472, 473, 474],
        472 => [470, 471, 472, 473, 474],
        473 => [470, 471, 472, 473, 474],
        474 => [470, 471, 472, 473, 474],
        476 => [477, 478, 479, 480, 481],
        477 => [477, 478, 479, 480, 481],
        478 => [477, 478, 479, 480, 481],
        479 => [477, 478, 479, 480, 481],
        480 => [477, 478, 479, 480, 481],
        481 => [477, 478, 479, 480, 481],
        482 => [483, 484, 485, 486, 487],
        483 => [483, 484, 485, 486, 487],
        484 => [483, 484, 485, 486, 487],
        485 => [483, 484, 485, 486, 487],
        486 => [483, 484, 485, 486, 487],
        487 => [483, 484, 485, 486, 487],
    }

    SHOP_ENTRY_FORCED_PRESENT = {
        [101, 5] => ["Master Key"],
    }

    def self.find_item_id_by_name(kind, name)
        data = case kind.to_s
               when "item" then $data_items
               when "weapon" then $data_weapons
               when "armor" then $data_armors
               end
        return nil unless data
        data.each_with_index do |obj, idx|
            return idx if obj && obj.name == name
        end
        nil
    end

    def self.inject_forced_shop_entries(map_id, event_id, goods)
        forced_names = SHOP_ENTRY_FORCED_PRESENT[[map_id, event_id]]
        return goods unless forced_names
        present_names = goods.map { |e| display_name("item", e[1]) if e[0] == 0 }.compact
        missing = forced_names - present_names
        return goods if missing.empty?
        injected = missing.map do |name|
            item_id = find_item_id_by_name("item", name)
            next nil unless item_id
            [0, item_id, 0, $data_items[item_id].price]
        end.compact
        goods + injected
    end

    def self.compose_shop_active?
        defined?(EasyCompose) && $game_switches && $game_switches[EasyCompose::SID] ? true : false
    end

    def self.shop_entry_object(entry)
        case entry[0].to_i
        when 0 then $data_items[entry[1].to_i]
        when 1 then $data_weapons[entry[1].to_i]
        when 2 then $data_armors[entry[1].to_i]
        end
    end

    def self.clear_shop_recipe_overrides
        @shop_recipe_overrides = {}
    end

    def self.shop_object_key(obj)
        return nil if obj.nil? || !obj.respond_to?(:id)
        [obj.class.to_s, obj.id.to_i]
    end

    def self.copy_compose_recipe(recipe)
        result = {}
        return result unless recipe
        recipe.each do |kind, entries|
            result[kind] = {}
            entries.each { |id, count| result[kind][id] = count } if entries
        end
        result
    end

    def self.compose_recipe_for_entry(entry)
        obj = shop_entry_object(entry)
        return nil unless obj && obj.respond_to?(:easy_compose_item_list)
        copy_compose_recipe(obj.easy_compose_item_list)
    end

    def self.register_shop_recipe_override(obj, recipe)
        key = shop_object_key(obj)
        return unless key
        @shop_recipe_overrides ||= {}
        @shop_recipe_overrides[key] = copy_compose_recipe(recipe)
    end

    def self.shop_recipe_override(obj)
        return nil if $ap_vanilla
        return nil unless defined?(EasyCompose)
        return nil unless $game_switches && $game_switches[EasyCompose::SID]
        @shop_recipe_overrides ||= {}
        @shop_recipe_overrides[shop_object_key(obj)]
    end

    def self.install_compose_patch
        return if @compose_patch_installed
        return unless defined?(EasyCompose) && defined?(RPG::BaseItem) && RPG::BaseItem.method_defined?(:easy_compose_item_list)
        @compose_patch_installed = true
        RPG::BaseItem.class_eval do
            alias bs2r52_easy_compose_item_list easy_compose_item_list
            def easy_compose_item_list
                recipe = BS2Randomizer.shop_recipe_override(self)
                return recipe if recipe
                bs2r52_easy_compose_item_list
            end
        end
    end

    def self.shuffled_shop_entry(entry, used = nil)
        return entry if shop_entry_protected?(entry)
        type_code, item_id = entry[0], entry[1]
        kind = case type_code
               when 0 then "item"
               when 1 then "weapon"
               when 2 then "armor"
               end
        return entry if kind && has_ap_location?(kind, item_id)
        pools = shop_replacement_pool
        available_types = [0, 1, 2].select { |t| !pools[t].empty? }
        return entry if available_types.empty?
        base_key = "shop:#{type_code}:#{item_id}"
        chosen_type = available_types[hash_value("#{base_key}:type") % available_types.length]
        replacement = pick(pools[chosen_type], "#{base_key}:within_type")
        if used && replacement
            tries = 0
            while used[replacement] && tries < 25
                tries += 1
                replacement = pick(pools[chosen_type], "#{base_key}:within_type:retry#{tries}")
            end
            used[replacement] = true
        end
        return entry unless replacement
        new_type, new_id = replacement
        [new_type, new_id, 1, shop_entry_original_price(entry)]
    end
end

module BattleManager
    class << self
        alias bs2ap_process_victory process_victory
        def process_victory
            unless BS2Randomizer.in_endless_floor?
                troop_id = $game_troop.instance_variable_get(:@troop_id) if defined?($game_troop) && $game_troop
                BS2Randomizer.grant_boss_souls_for_troop(troop_id) if troop_id
                if defined?($ap_pending_arena_soul_troop_id) && $ap_pending_arena_soul_troop_id
                    BS2Randomizer.grant_boss_souls_for_troop($ap_pending_arena_soul_troop_id)
                    $ap_pending_arena_soul_troop_id = nil
                end
            end
            bs2ap_process_victory
        end
    end
end

class Game_Event < Game_Character
    AP_PICKUP_IGNORE_OWNED = {
        [54, 4]   => [69, "CC: Drink Me"],
        [136, 3]  => [70, "CC: Eat Me"],
    }

    AP_GRIFFY_AFTER_FIGHT_EVENTS = [[104, 7], [104, 8]]
    AP_GRIFFY_FIGHT_FLAG = "BS2: Griffy Fight Done"

    VERNAI_EVENT = [108, 30]
    VERNAI_PROGRESS_VARIABLE = 97
    VERNAI_BOSS_SWITCH = 89

    def bs2ap_normalize_vernai_progress
        return unless $game_map && $game_map.map_id == VERNAI_EVENT[0] && @id == VERNAI_EVENT[1]
        return if $game_switches[VERNAI_BOSS_SWITCH]
        met = $game_self_switches[[VERNAI_EVENT[0], VERNAI_EVENT[1], "A"]]
        ceiling = met ? 3 : 2
        if $game_variables[VERNAI_PROGRESS_VARIABLE].to_i > ceiling
            $game_variables[VERNAI_PROGRESS_VARIABLE] = ceiling
        end
    end

    alias bs2r7_conditions_met? conditions_met?
    def conditions_met?(page)
        c = page.condition
        bs2ap_normalize_vernai_progress
        if $game_map && AP_GRIFFY_AFTER_FIGHT_EVENTS.include?([$game_map.map_id, @id]) &&
           c.variable_valid && c.variable_id == 88 && c.variable_value >= 3
            done = defined?($ap_checked_locations) && $ap_checked_locations &&
                   ($ap_checked_locations[AP_GRIFFY_FIGHT_FLAG] ||
                    $ap_checked_locations["GotH: Fairy Tale [The Fox and The Grapes]"])
            return false unless done
        end
        entry = AP_PICKUP_IGNORE_OWNED[[$game_map.map_id, @id]]
        if entry && c.item_valid && c.item_id == entry[0]
            sent = defined?($ap_checked_locations) && $ap_checked_locations && $ap_checked_locations[entry[1]]
            return false unless sent
        end
        bs2r7_conditions_met?(page)
    end

    alias bs2ap_event_start start
    def start
        BS2Randomizer.check_mist_fog_wall_interact_trigger($game_map.map_id, @id)
        switch_id = BS2Randomizer.mist_fog_wall_switch($game_map.map_id, @id)
        if switch_id && !$game_switches[switch_id]
            alt_switch_id = BS2Randomizer.mist_fog_wall_alt_bypass_switch($game_map.map_id, @id)
            unless alt_switch_id && $game_switches[alt_switch_id]
                $game_message.add("The fog is too dense to push through here.")
                return
            end
        end
        if !empty? && BS2Randomizer.boss_arena_blocked?($game_map.map_id, @id)
            unless $ap_pending_fog_return || $game_message.busy?
                $game_message.add(BS2Randomizer::BOSS_ARENA_BLOCKED_MESSAGE)
                $ap_pending_fog_return = BS2Randomizer.boss_arena_exit_for($game_player.x)
            end
            return
        end
        BS2Randomizer.check_elevator_interact_trigger($game_map.map_id, @id)
        #------------------------------------------------------------------
        #------------------------------------------------------------------
        BS2Randomizer.check_covenant_npc_interact_trigger($game_map.map_id, @id)
        covenant_switch_id = BS2Randomizer.covenant_npc_switch($game_map.map_id, @id)
        if covenant_switch_id && !$game_switches[covenant_switch_id]
            $game_message.add(BS2Randomizer::COVENANT_BLOCKED_MESSAGE)
            return
        end
        bs2ap_event_start
    end

    alias bs2r_event_refresh refresh
    def refresh
        if $game_map && $game_map.map_id == 130 && @id == 2
            original_59 = $game_switches[59]
            $game_switches[59] = true
            bs2r_event_refresh
            $game_switches[59] = original_59
        else
            bs2r_event_refresh
        end
    end

    RED_HOOD_WORLD_APPEARANCE_EVENTS = [
        [53, 66],
    ]
end

class Scene_Map < Scene_Base
    alias bs2r_red_hood_poll_update update
    def update
        bs2r_red_hood_poll_update
        auto_meet_red_hood = defined?($ap_auto_meet_red_hood) ? $ap_auto_meet_red_hood : true
        if auto_meet_red_hood && defined?($game_switches) && $game_switches && defined?($game_variables) && $game_variables
            $game_switches[178] = true
            $game_variables[9] = [$game_variables[9].to_i, 1].max
        end
    end
end

class Scene_Map < Scene_Base
    alias bs2r_scene_map_start start
    def start
        bs2r_scene_map_start
        BS2Randomizer.prewarm_door_map
        return unless $game_map
        targets = [[130, 2], [104, 8], [143, 48], [57, 59], [137, 13]] + Game_Event::RED_HOOD_WORLD_APPEARANCE_EVENTS
        targets.each do |map_id, event_id|
            next unless $game_map.map_id == map_id
            ev = $game_map.events[event_id]
            ev.refresh if ev
        end
    end
end


#==============================================================================
#==============================================================================
module ArchipelagoLocations
    $ap_item_id_to_name = {}
    $ap_location_name_to_id = {}

    def self.log_ap_activity(text)
        File.open(AP_ACTIVITY_LOG_FILE, "a", encoding: "UTF-8") do |f|
            f.puts("[#{Time.now.strftime('%H:%M:%S')}] #{text}")
        end
    rescue => e
        puts "[Archipelago_Combined] Could not write to #{AP_ACTIVITY_LOG_FILE}: #{e.message}"
    end

    $ap_datapackage_ready = false

    def self.request_datapackage!
        $archipelago.client_socket.send([{ cmd: "GetDataPackage", games: [$archipelago_gamename] }].to_json)
    end

    def self.ingest_datapackage(msg)
        game_data = msg["data"]["games"][$archipelago_gamename]
        return unless game_data
        (game_data["item_name_to_id"] || {}).each { |name, id| $ap_item_id_to_name[id] = name }
        $ap_location_name_to_id = game_data["location_name_to_id"] || {}
        $ap_datapackage_ready = true
        puts "[Archipelago_Combined] DataPackage loaded: #{$ap_item_id_to_name.length} items, #{$ap_location_name_to_id.length} locations"
    end

    def self.resolve_location_id(name)
        $ap_location_name_to_id[name]
    end

    LOCKED_EVENT_ITEM_ID_TO_NAME = {
        396500350 => "Entered Rabbit Hole",
        396500351 => "Through Oxward Gate",
        396500352 => "Door to Elizabeth",
        396500353 => "Door to PoF",
        396500354 => "Progression 1",
        396500355 => "Progression 2",
        396500356 => "Progression 3",
        396500357 => "Progression 4",
        396500358 => "Progression 5",
        396500359 => "Progression 6",
        396500360 => "Progression 7",
        396500361 => "Progression 8",
        396500362 => "Progression 9",
        396500363 => "Progression 10",
        396500364 => "Ending G Achieved",
        396500365 => "Elevator to BFM",
        396500366 => "Defeated Hein",
        396500367 => "Alice Flame CR",
        396500368 => "Alice Flame BoG",
        396500369 => "Alice Flame RCF",
        396500370 => "Alice Flame OWU",
        396500371 => "Alice Flame ETP",
        396500372 => "Alice Flame QL",
        396500373 => "Red Hood Met 1",
        396500374 => "Red Hood Met 2",
        396500375 => "Red Hood Met 3",
        396500376 => "Red Hood Met 4",
        396500377 => "Red Hood Met 5",
        396500378 => "Red Hood Met 6",
        396500379 => "Red Hood Met 7",
        396500380 => "Red Hood Met 8",
        396500381 => "Red Hood Met 9",
        396500382 => "Red Hood Met 10",
        396500383 => "Ending G Obtainable",
        396500384 => "Past the Whale",
    }

    def self.resolve_item_name(item_id)
        $ap_item_id_to_name[item_id] || LOCKED_EVENT_ITEM_ID_TO_NAME[item_id]
    end

    $ap_checked_locations = {}

    def self.check!(kind, map_id, original_id)
        name = BS2Randomizer.ap_location_name(kind, map_id, original_id)
        return unless name
        send_check(name)
    end

    def self.send_check(name)
        return if BS2Randomizer.in_endless_floor?
        return if $ap_checked_locations[name]
        unless $ap_datapackage_ready

            Thread.new { sleep 0.5; send_check(name) }
            return
        end
        id = resolve_location_id(name)
        unless id
            puts "[Archipelago_Combined] Location '#{name}' not found in DataPackage -- check locations.json for a typo/mismatch."
            return
        end
        $ap_checked_locations[name] = true
        $archipelago.client_socket.send([{ cmd: "LocationChecks", locations: [id] }].to_json)
        ArchipelagoLocations.log_ap_activity("CHECKED: #{name}")
    end


    def self.name_to_db_lookup
        return @name_to_db_lookup if @name_to_db_lookup
        @name_to_db_lookup = {}
        [[$data_items, :item], [$data_weapons, :weapon], [$data_armors, :armor]].each do |data, type|
            next unless data
            data.each_with_index do |obj, id|
                next if id == 0 || obj.nil? || obj.name.to_s.empty?
                @name_to_db_lookup[obj.name.to_s] ||= [type, id]
            end
        end
        @name_to_db_lookup
    end

    RECEIVED_POPUP_TYPES = {item: 0, weapon: 1, armor: 2}
    RECEIVED_POPUP_MAX_LIVE = 3
    RECEIVED_POPUP_GAP_FRAMES = 15
    RECEIVED_POPUP_BACKLOG_LIMIT = 8

    def self.received_popup_queue
        $ap_received_popup_queue ||= []
    end

    def self.sender_label(slot)
        return nil if slot.nil? || slot == $ap_own_slot
        name = ($ap_player_names || {})[slot].to_s
        return nil if name.empty?
        name.length > 22 ? name[0, 21] + "..." : name
    end

    def self.queue_received_popup(entry)
        return unless defined?(Window_Getinfo)
        return if BS2Randomizer.in_endless_floor?
        received_popup_queue << (entry + [sender_label($ap_current_item_sender)])
    end

    def self.received_popups_ready?
        defined?(Window_Getinfo) && $game_temp && $game_temp.respond_to?(:streffect) &&
            $game_temp.streffect && $game_temp.respond_to?(:getinfo_size) && $game_temp.getinfo_size
    end

    def self.show_received_popup(entry)
        $ap_popup_only = true
        begin
            window = case entry[0]
                     when :item, :weapon, :armor
                         label = case entry[0]
                                 when :item   then CUSTOM_GET_WINDOW::ITEM_TEXT_ADD
                                 when :weapon then CUSTOM_GET_WINDOW::WEAPON_TEXT_ADD
                                 else              CUSTOM_GET_WINDOW::ARMOR_TEXT_ADD
                                 end
                         label += " (from #{entry[2]})" if entry[2]
                         Window_Getinfo.new(entry[1], RECEIVED_POPUP_TYPES[entry[0]], label, 1)
                     when :summary
                         Window_Getinfo.new("#{entry[1]} items received", 5, CUSTOM_GET_WINDOW::ITEM_TEXT_ADD, 0)
                     when :text
                         text_label = CUSTOM_GET_WINDOW::ITEM_TEXT_ADD
                         text_label += " (from #{entry[2]})" if entry[2]
                         Window_Getinfo.new(entry[1], 5, text_label, 0)
                     end
            $game_temp.streffect.push(window) if window
        rescue StandardError => e
            puts "[Archipelago_Combined] Could not show item popup: #{e.message}"
        ensure
            $ap_popup_only = false
        end
    end

    DEBUG_GRANT_KEY = :F6
    DEBUG_GRANT_ITEM_ID = 84

    def self.debug_grant_item
        return unless Input.triggerex?(DEBUG_GRANT_KEY)
        item = $data_items[DEBUG_GRANT_ITEM_ID]
        return unless item && $game_party
        $ap_giving = true
        begin
            $game_party.gain_item(item, 1)
        ensure
            $ap_giving = false
        end
        queue_received_popup([:item, DEBUG_GRANT_ITEM_ID])
    end

    def self.update_received_popups
        queue = received_popup_queue
        return if queue.empty?
        return unless received_popups_ready?
        if queue.size > RECEIVED_POPUP_BACKLOG_LIMIT
            total = queue.inject(0) { |sum, e| sum + (e[0] == :summary ? e[1] : 1) }
            queue.clear
            queue << [:summary, total]
        end
        @received_popup_wait = [(@received_popup_wait || 0) - 1, 0].max
        return if @received_popup_wait > 0
        return if $game_temp.getinfo_size.compact.size >= RECEIVED_POPUP_MAX_LIVE
        show_received_popup(queue.shift)
        @received_popup_wait = RECEIVED_POPUP_GAP_FRAMES
    end

    def self.grant_from_name(name)
        if defined?($name_based_receiveditem_methods) && $name_based_receiveditem_methods[name.to_s]
            method_src = $name_based_receiveditem_methods[name.to_s]
            eval(method_src)
            queue_received_popup([:text, name.to_s]) unless method_src == 'nil'
            return true
        end

        type, id = name_to_db_lookup[name.to_s]
        return false unless type
        case type
        when :item   then $game_party.gain_item($data_items[id], 1)
        when :weapon then $game_party.gain_item($data_weapons[id], 1)
        when :armor  then $game_party.gain_item($data_armors[id], 1)
        end
        queue_received_popup([type, id])
        true
    end
end

#--------------------------------------------------------------------------
#--------------------------------------------------------------------------
class Game_Interpreter
    alias bs2r4_command_201 command_201
    alias bs2r4_command_301 command_301
    alias bs2r4_command_126 command_126
    alias bs2r4_command_127 command_127
    alias bs2r4_command_128 command_128
    alias bs2r4_command_121 command_121
    alias bs2r7_command_123 command_123
    alias bs2r6_command_117 command_117
    alias bs2r9_command_302 command_302

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    def command_302
        map_id = $game_map ? $game_map.map_id : nil
        $ap_shop_randomization_excluded = BS2Randomizer.shop_excluded?(map_id, @event_id)
        $ap_current_shop_map_id = map_id
        $ap_current_shop_event_id = @event_id
        bs2r9_command_302
    end

    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    DEATH_LINK_COMMON_EVENT_ID = 11

    def command_117
        if @params[0] == DEATH_LINK_COMMON_EVENT_ID && $ap_death_link_enabled &&
           $archipelago && $archipelago.client_connect_status == Archipelago::ConnectStatus::CONNECTED
            deathlink_packet = [{
                cmd: "Bounce",
                tags: ["DeathLink"],
                data: {
                    time: Time.now.to_i,
                    source: $archipelago.connect_info["name"],
                    cause: "#{$archipelago.connect_info['name']} died.",
                },
            }].to_json
            $archipelago.client_socket.send(deathlink_packet)
        end
        #------------------------------------------------------------------
        #------------------------------------------------------------------
        if @params[0] == 34
            prevent_covenant_purge = defined?($ap_prevent_covenant_purge) ? $ap_prevent_covenant_purge : true
            if prevent_covenant_purge && defined?($game_variables) && $game_variables && $game_variables[11].to_i >= 10
                original_602 = $game_switches[602]
                $game_switches[602] = true
                bs2r6_command_117
                $game_switches[602] = original_602
                return true
            end
        end
        #------------------------------------------------------------------
        #------------------------------------------------------------------
        if @params[0] == 266
            $ap_true_pre_dungeon_inventory = {
                items:   ($game_party.instance_variable_get(:@items)   || {}).dup,
                weapons: ($game_party.instance_variable_get(:@weapons) || {}).dup,
                armors:  ($game_party.instance_variable_get(:@armors)  || {}).dup,
                gold:    $game_party.gold,
            }
        end
        if @params[0] == 268
            current_bonedust = $game_party.instance_variable_get(:@items)[95]
            original_params = @params
            @params = [267]
            bs2r6_command_117
            @params = original_params
            if $ap_true_pre_dungeon_inventory
                restored_items = $ap_true_pre_dungeon_inventory[:items].dup
                restored_items[95] = current_bonedust
                $game_party.instance_variable_set(:@items,   restored_items)
                $game_party.instance_variable_set(:@weapons, $ap_true_pre_dungeon_inventory[:weapons].dup)
                $game_party.instance_variable_set(:@armors,  $ap_true_pre_dungeon_inventory[:armors].dup)
                $ap_ringlink_mute = true
                begin
                    $game_party.gain_gold($ap_true_pre_dungeon_inventory[:gold] - $game_party.gold)
                ensure
                    $ap_ringlink_mute = false
                end
            end
            return true
        end
        bs2r6_command_117
    end

end


#------------------------------------------------------------------------
#------------------------------------------------------------------------
class Scene_Map < Scene_Base
    alias bs2r11_update update
    def update
        bs2r11_update
        if defined?($ap_pending_deathlinks) && $ap_pending_deathlinks && !$ap_pending_deathlinks.empty? &&
           $game_map && $game_map.interpreter && !$game_map.interpreter.running?
            $ap_pending_deathlinks.pop(true) rescue nil
            $game_map.interpreter.setup($data_common_events[Game_Interpreter::DEATH_LINK_COMMON_EVENT_ID].list)
        end

        if defined?($ap_pending_item_grants) && $ap_pending_item_grants && !$ap_pending_item_grants.empty? &&
           $game_map && $game_map.interpreter && !$game_map.interpreter.running?
            item = $ap_pending_item_grants.pop(true) rescue nil
            item_sender = nil
            item, item_sender = item if item.is_a?(Array)
            if item
                $ap_giving = true
                $ap_current_item_sender = item_sender
                begin
                    name = ArchipelagoLocations.resolve_item_name(item)
                    handled = name ? ArchipelagoLocations.grant_from_name(name) : false
                    if handled
                        ArchipelagoLocations.log_ap_activity("RECEIVED: #{name}")
                    else
                        ArchipelagoLocations.log_ap_activity("RECEIVED (unhandled): #{name.inspect} (id #{item})")
                        eval_target = $expanded_receiveditem_methods.fetch(item, "puts \"[Archipelago_Combined] No defined method for ReceivedItem ID #{item}!\"")
                        eval(eval_target)
                    end
                ensure
                    $ap_giving = false
                    $ap_current_item_sender = nil
                end
            end
        end

        ArchipelagoLocations.update_received_popups
        ArchipelagoLocations.debug_grant_item

        (1..10).each do |n|
            BS2Randomizer.check_locked_variable_trigger(11, n, "LD: Progression #{n}")
        end

        (1..10).each do |n|
            BS2Randomizer.check_locked_variable_trigger(9, n, "BS2: Red Hood Met #{n}")
        end

        BS2Randomizer.check_whale_crossing

        if defined?($game_switches) && $game_switches && $game_switches[517]
            ArchipelagoLocations.send_check("LD: Ending G Obtainable")
        end

        if defined?($ap_start_with_run_like_dodo) && $ap_start_with_run_like_dodo &&
           defined?($game_actors) && $game_actors
            (2..10).each do |actor_id|
                actor = $game_actors[actor_id]
                next unless actor
                actor.learn_skill(340)
            end
        end
    end
end


class Game_Interpreter
    alias bs2r6_command_111 command_111
    def command_111
        kind = case @params[0]
               when 8 then "item"
               when 9 then "weapon"
               when 10 then "armor"
               end
        forced = kind && BS2Randomizer.force_not_owned_branch?(self, kind, @params[1])
        if forced == :not_owned
            @branch[@indent] = false
            command_skip
            return true
        elsif forced == :owned
            @branch[@indent] = true
            return true
        end
        bs2r6_command_111
    end

    VERNAI_SKIP_AHEAD = {map_id: 108, event_id: 30, variable_id: 97, from: 3, to: 7}

    alias bs2r8_command_122 command_122
    def command_122
        skip = VERNAI_SKIP_AHEAD
        herb_flask_given = @map_id == skip[:map_id] && @event_id == skip[:event_id] &&
                           @params[0].to_i <= skip[:variable_id] && @params[1].to_i >= skip[:variable_id] &&
                           @params[2].to_i == 1 &&
                           $game_variables[skip[:variable_id]].to_i == skip[:from]
        result = bs2r8_command_122
        if herb_flask_given && $game_variables[skip[:variable_id]].to_i < skip[:to]
            $game_variables[skip[:variable_id]] = skip[:to]
        end
        if @map_id == 104 && @event_id == 8 && @params[0].to_i <= 88 && @params[1].to_i >= 88 &&
           defined?($ap_checked_locations) && $ap_checked_locations
            $ap_checked_locations[Game_Event::AP_GRIFFY_FIGHT_FLAG] = true
        end
        result
    end



    #--------------------------------------------------------------------
    #--------------------------------------------------------------------
    ENDING_TRIGGERS = {
        "true_ending" => [
            {map_id: 391, event_id: 2, switch_id: 792},
        ],
        "good_ending" => [
            {map_id: 187, event_id: 6, switch_id: 513},
        ],
        "common_endings" => [
            {map_id: 175, event_id: 6, switch_id: 507},  # A Ending
            {map_id: 175, event_id: 6, switch_id: 509},  # C Ending
            {map_id: 175, event_id: 6, switch_id: 510},  # D Ending
            {map_id: 175, event_id: 6, switch_id: 511},  # E Ending
        ],
        "ending_a" => [
            {map_id: 175, event_id: 6, switch_id: 507},
        ],
        "ending_b" => [
            {map_id: 192, event_id: 2, switch_id: 508},
        ],
        "ending_c" => [
            {map_id: 175, event_id: 6, switch_id: 509},
        ],
        "ending_d" => [
            {map_id: 175, event_id: 6, switch_id: 510},
        ],
        "ending_e" => [
            {map_id: 175, event_id: 6, switch_id: 511},
        ],
        "ending_f" => [
            {map_id: 179, event_id: 3, switch_id: 512},  # F Ending
        ],
    }
    AP_CLIENT_STATUS_GOAL = 30

    ENDING_G_TRIGGER = {map_id: 187, event_id: 6, switch_id: 513}

    VERNAI_DEATH_FLAG = {map_id: 108, event_id: 5, switch_id: 468, boss_switch_id: 89}

    def command_121
        flag = VERNAI_DEATH_FLAG
        if BS2Randomizer.map_id(self) == flag[:map_id] &&
           instance_variable_get(:@event_id) == flag[:event_id] &&
           @params[0] <= flag[:switch_id] && flag[:switch_id] <= @params[1] &&
           @params[2] == 0 && !$game_switches[flag[:boss_switch_id]]
            return true
        end
        trigger = ENDING_G_TRIGGER
        if BS2Randomizer.map_id(self) == trigger[:map_id] &&
           instance_variable_get(:@event_id) == trigger[:event_id] &&
           @params[0] <= trigger[:switch_id] && trigger[:switch_id] <= @params[1] &&
           @params[2] == 0
            ArchipelagoLocations.send_check("LD: Ending G Achieved")
        end

        triggers = ENDING_TRIGGERS[$ap_goal] || []
        triggers.each do |trigger|
            next unless BS2Randomizer.map_id(self) == trigger[:map_id]
            next unless instance_variable_get(:@event_id) == trigger[:event_id]
            next unless @params[0] <= trigger[:switch_id] && trigger[:switch_id] <= @params[1]
            next unless @params[2] == 0 # 0 = ON, 1 = OFF
            if $archipelago && $archipelago.client_connect_status == Archipelago::ConnectStatus::CONNECTED
                $archipelago.update_status(AP_CLIENT_STATUS_GOAL)
                $archipelago.say("!release")
            end
        end
        was_in_endless_floor = BS2Randomizer.in_endless_floor?
        bs2r4_command_121
        if was_in_endless_floor && !BS2Randomizer.in_endless_floor? && $ap_pending_endless_floor_items
            pending = $ap_pending_endless_floor_items
            $ap_pending_endless_floor_items = []
            pending.each do |item, amount, include_equip|
                $game_party.bs2ap_gain_item(item, amount, include_equip)
            end
        end
    end

    def command_123
        bs2r7_command_123
        BS2Randomizer.check_locked_door_selfswitch_trigger(self, @params[0]) if @params[1] == 0 # 0 = ON, 1 = OFF
    end

    def command_201
        BS2Randomizer.check_locked_door_transfer_trigger(self)

        if !BS2Randomizer.intro_map?(self) && BS2Randomizer.enabled?("room_transition_randomization") && @params[0] == 0
            destination = BS2Randomizer.shuffled_destination(self, @params)
            if destination
                original = @params
                @params = [0, destination[0], destination[1], destination[2], destination[3], destination[4]]
                begin
                    return bs2r4_command_201
                ensure
                    @params = original
                end
            end
        end
        bs2r4_command_201
    end

    def command_301
        if !BS2Randomizer.intro_map?(self) && BS2Randomizer.enabled?("enemy_randomization")
            if BS2Randomizer::BOSS_ARENA_MAP_IDS.include?(BS2Randomizer.map_id(self))
                original_id = BS2Randomizer.original_troop_id(self)
                $ap_pending_arena_soul_troop_id =
                    BS2Randomizer::BOSS_SOUL_TROOP_TRIGGERS.key?(original_id) ? original_id : nil
            else
                $ap_pending_arena_soul_troop_id = nil
            end
            troop_id = BS2Randomizer.random_troop(self)
            if troop_id
                original = @params
                @params = [0, troop_id, @params[2], @params[3]]
                begin
                    return bs2r4_command_301
                ensure
                    @params = original
                end
            end
        else
            $ap_pending_arena_soul_troop_id = nil
        end
        bs2r4_command_301
    end


    def command_126
        if BS2Randomizer.protected_from_removal?(self, "item", @params[0])
            value = operate_value(@params[1], @params[2], @params[3])
            return true if value < 0
        end
        excluded = BS2Randomizer.excluded_event?(self)
        $ap_excluded_event_grant = true if excluded
        begin
            if !BS2Randomizer.intro_map?(self) && !BS2Randomizer.never_shuffle_item?(@params[0]) &&
               !BS2Randomizer.protected_bloody_key?(self, @params) &&
               !excluded &&
               !BS2Randomizer.excluded_by_name?("item", @params[0]) &&
               !BS2Randomizer.in_endless_floor?
                value = operate_value(@params[1], @params[2], @params[3])
                if value > 0
                    name = BS2Randomizer.ap_location_name("item", BS2Randomizer.map_id(self), @params[0].to_i)
                    if name
                        ArchipelagoLocations.send_check(name)
                        vanilla_name = BS2Randomizer.display_name("item", @params[0].to_i)
                        bs2r4_command_126 if ["Drink Me", "Eat Me"].include?(vanilla_name)
                        return true
                    end
                    if BS2Randomizer.region_pool("item", BS2Randomizer.map_id(self)).include?(@params[0].to_i)
                        shuffled = BS2Randomizer.shuffled_non_ap_item_id("item", BS2Randomizer.map_id(self), @params[0].to_i)
                        if shuffled != @params[0].to_i
                            original = @params
                            @params = [shuffled, @params[1], @params[2], @params[3]]
                            begin
                                return bs2r4_command_126
                            ensure
                                @params = original
                            end
                        end
                    end
                end
            end
            bs2r4_command_126
        ensure
            $ap_excluded_event_grant = false if excluded
        end
    end

    def command_127
        if BS2Randomizer.protected_from_removal?(self, "weapon", @params[0])
            value = operate_value(@params[1], @params[2], @params[3])
            return true if value < 0
        end
        excluded = BS2Randomizer.excluded_event?(self)
        $ap_excluded_event_grant = true if excluded
        begin
            if !BS2Randomizer.intro_map?(self) && !excluded && !BS2Randomizer.excluded_by_name?("weapon", @params[0]) &&
               !BS2Randomizer.in_endless_floor?
                value = operate_value(@params[1], @params[2], @params[3])
                if value > 0
                    name = BS2Randomizer.ap_location_name("weapon", BS2Randomizer.map_id(self), @params[0].to_i)
                    if name
                        ArchipelagoLocations.send_check(name)
                        return true
                    end
                    if BS2Randomizer.region_pool("weapon", BS2Randomizer.map_id(self)).include?(@params[0].to_i)
                        shuffled = BS2Randomizer.shuffled_non_ap_item_id("weapon", BS2Randomizer.map_id(self), @params[0].to_i)
                        if shuffled != @params[0].to_i
                            original = @params
                            @params = [shuffled, @params[1], @params[2], @params[3], @params[4]]
                            begin
                                return bs2r4_command_127
                            ensure
                                @params = original
                            end
                        end
                    end
                end
            end
            bs2r4_command_127
        ensure
            $ap_excluded_event_grant = false if excluded
        end
    end

    def command_128
        if BS2Randomizer.protected_from_removal?(self, "armor", @params[0])
            value = operate_value(@params[1], @params[2], @params[3])
            return true if value < 0
        end
        excluded = BS2Randomizer.excluded_event?(self)
        $ap_excluded_event_grant = true if excluded
        begin
            if !BS2Randomizer.intro_map?(self) && !excluded && !BS2Randomizer.excluded_by_name?("armor", @params[0]) &&
               !BS2Randomizer.in_endless_floor?
                value = operate_value(@params[1], @params[2], @params[3])
                if value > 0
                    name = BS2Randomizer.ap_location_name("armor", BS2Randomizer.map_id(self), @params[0].to_i)
                    if name
                        ArchipelagoLocations.send_check(name)
                        return true
                    end
                    if BS2Randomizer.region_pool("armor", BS2Randomizer.map_id(self)).include?(@params[0].to_i)
                        shuffled = BS2Randomizer.shuffled_non_ap_item_id("armor", BS2Randomizer.map_id(self), @params[0].to_i)
                        if shuffled != @params[0].to_i
                            original = @params
                            @params = [shuffled, @params[1], @params[2], @params[3], @params[4]]
                            begin
                                return bs2r4_command_128
                            ensure
                                @params = original
                            end
                        end
                    end
                end
            end
            bs2r4_command_128
        ensure
            $ap_excluded_event_grant = false if excluded
        end
    end
end

#--------------------------------------------------------------------------
#--------------------------------------------------------------------------
class Scene_Shop < Scene_MenuBase
    alias bs2r5_prepare prepare
    def prepare(goods, purchase_only)
        BS2Randomizer.clear_shop_recipe_overrides
        BS2Randomizer.install_compose_patch
        goods = BS2Randomizer.inject_forced_shop_entries($ap_current_shop_map_id, $ap_current_shop_event_id, goods)
        if BS2Randomizer.enabled?("shop_item_randomization") && !$ap_shop_randomization_excluded
            compose = BS2Randomizer.compose_shop_active?
            originals = compose ? goods.map { |entry| BS2Randomizer.compose_recipe_for_entry(entry) } : nil
            used = compose ? {} : nil
            shuffled = goods.map { |entry| BS2Randomizer.shuffled_shop_entry(entry, used) }
            if compose
                shuffled.each_with_index do |new_entry, i|
                    next if new_entry[0] == goods[i][0] && new_entry[1] == goods[i][1]
                    next unless originals[i]
                    BS2Randomizer.register_shop_recipe_override(BS2Randomizer.shop_entry_object(new_entry), originals[i])
                end
            end
            goods = shuffled
        end
        bs2r5_prepare(goods, purchase_only)
    end

    alias bs2ap_do_buy do_buy
    def do_buy(number)
        $ap_shop_purchase = true
        begin
            bs2ap_do_buy(number)
        ensure
            $ap_shop_purchase = false
        end
    end
end

#--------------------------------------------------------------------------
#--------------------------------------------------------------------------
BS2Randomizer.install_compose_patch

class Game_Actor < Game_Battler
    alias bs2ap_trade_item_with_party trade_item_with_party
    def trade_item_with_party(new_item, old_item)
        $ap_equip_transfer = true
        begin
            bs2ap_trade_item_with_party(new_item, old_item)
        ensure
            $ap_equip_transfer = false
        end
    end
end

#--------------------------------------------------------------------------
#--------------------------------------------------------------------------
class Game_Party < Game_Unit
    if method_defined?(:item_keep)
        alias bs2ap_item_keep item_keep
        def item_keep(item, number, get = false)
            previous = $ap_storage_transfer
            $ap_storage_transfer = true
            begin
                bs2ap_item_keep(item, number, get)
            ensure
                $ap_storage_transfer = previous
            end
        end
    end
end

class Game_Party < Game_Unit
    alias bs2ap_gain_item gain_item
    def gain_item(item, amount, include_equip = false)
        return if $ap_popup_only
        return bs2ap_gain_item(item, amount, include_equip) if $ap_storage_transfer
        kind = case item
               when RPG::Item   then "item"
               when RPG::Weapon then "weapon"
               when RPG::Armor  then "armor"
               end
        if item && amount > 0 && !$ap_giving && !$ap_equip_transfer && !$ap_excluded_event_grant && !$ap_shop_purchase && !BS2Randomizer.in_endless_floor?
            if kind && !BS2Randomizer.excluded_by_name?(kind, item.id) && BS2Randomizer.has_ap_location?(kind, item.id)
                current_map_id = $game_map ? $game_map.map_id : 0
                name = BS2Randomizer.ap_location_name(kind, current_map_id, item.id)
                if name
                    ArchipelagoLocations.send_check(name)
                    return # don't grant locally -- AP will send the real item back
                end
            end
        end
        if item && amount > 0 && $ap_giving && BS2Randomizer.in_endless_floor?
            ($ap_pending_endless_floor_items ||= []) << [item, amount, include_equip]
            return
        end
        bs2ap_gain_item(item, amount, include_equip)
        if kind == "weapon" && item
            chain = BS2Randomizer::WEAPON_UPGRADE_CHAINS[item.id]
            if chain
                base_id = chain.min - 1
                base_obj = $data_weapons[base_id]
                common_event = $data_common_events[7]
                if base_obj && common_event
                    bs2ap_gain_item(base_obj, 1, false)
                    temp_interpreter = Game_Interpreter.new
                    temp_interpreter.setup(common_event.list, 0)
                    safety_cap = 2000
                    while temp_interpreter.running? && safety_cap > 0
                        temp_interpreter.update
                        safety_cap -= 1
                    end
                    puts "[Archipelago_Combined] Common Event 007 did not finish within the safety cap -- upgrade-chain fix may not have fully applied." if safety_cap <= 0
                    bs2ap_gain_item(base_obj, -1, false)
                end
            end
        end
    end
end

#==============================================================================
#==============================================================================
    def restart_archipelago

        BS2Randomizer.build_ap_randomized_items!

        $ap_tags = []
        # RingLink's tag is added after connecting, once slot_data says whether
        # it's enabled (same pattern as DeathLink below).
        $ringlink_enabled = false
        $ringlink_gold_per_ring = 100
        $ap_pending_ringlink = Queue.new
        $ringlink_outbox = 0
        $ringlink_last_flush = Time.now
        $ap_ringlink_mute = false

        $archipelago = Archipelago::Client.new
        $archipelago.connect_info["game"] = $archipelago_gamename
        $archipelago.connect_info["items_handling"] = $archipelago_items_handling
        $archipelago.connect_info["tags"] = $ap_tags

        unhandled_items = Queue.new
        $ap_pending_deathlinks = Queue.new
        $archipelago.add_listener("DataPackage") { |msg| ArchipelagoLocations.ingest_datapackage(msg) }

        $archipelago.add_listener("Connected") do |msg|
            $ap_own_slot = msg["slot"]
            $ap_player_names = {}
            (msg["players"] || []).each do |player_info|
                next unless player_info.is_a?(Hash)
                $ap_player_names[player_info["slot"]] = (player_info["alias"] || player_info["name"]).to_s
            end
            $ap_goal = (msg["slot_data"] || {})["goal"] || "true_ending"
            $ap_death_link_enabled = (msg["slot_data"] || {})["death_link"] == true
            # Defaults to true (matching the YAML option's own default) if
            # somehow missing from slot_data, rather than silently treating
            # an old/incompatible server response as "off".
            slot_data = msg["slot_data"] || {}
            $ap_auto_meet_red_hood = slot_data.key?("auto_meet_red_hood") ? slot_data["auto_meet_red_hood"] == true : true
            $ap_skip_vernai_meetings = slot_data.key?("skip_vernai_meetings") ? slot_data["skip_vernai_meetings"] == true : true
            $ap_prevent_covenant_purge = slot_data.key?("prevent_covenant_purge") ? slot_data["prevent_covenant_purge"] == true : true
            # Off by default (matching the YAML option's own default) if
            # somehow missing from slot_data.
            $ap_start_with_run_like_dodo = slot_data.key?("start_with_run_like_dodo") ? slot_data["start_with_run_like_dodo"] == true : false
            if $ap_death_link_enabled && !$ap_tags.include?("DeathLink")
                $ap_tags << "DeathLink"
                connect_update_packet = [{
                    cmd: "ConnectUpdate",
                    tags: $ap_tags,
                    items_handling: $archipelago_items_handling,
                }].to_json
                $archipelago.client_socket.send(connect_update_packet)
            end
            # RingLink: enabled per slot by the ring_link YAML option.
            $ringlink_enabled = slot_data["ring_link"] == true
            if slot_data.key?("ring_link_gold_per_ring")
                $ringlink_gold_per_ring = [slot_data["ring_link_gold_per_ring"].to_i, 1].max
            end
            $ringlink_outbox = 0
            $ringlink_last_flush = Time.now
            if $ringlink_enabled && !$ap_tags.include?("RingLink")
                $ap_tags << "RingLink"
                ring_update_packet = [{
                    cmd: "ConnectUpdate",
                    tags: $ap_tags,
                    items_handling: $archipelago_items_handling,
                }].to_json
                $archipelago.client_socket.send(ring_update_packet)
            end
            ArchipelagoLocations.request_datapackage!
            Thread.new do
                loop do
                    ready = $receive_items_outside_map || SceneManager.scene_is?(Scene_Map)
                    if ready
                        item = unhandled_items.pop(true) rescue nil
                        if item
                            unless $ap_datapackage_ready
                                unhandled_items.push(item)
                                sleep 0.5
                                next
                            end
                            ($ap_pending_item_grants ||= Queue.new).push(item)
                            sleep 0.1
                        else
                            sleep 0.1
                        end
                    else
                        sleep 0.5
                    end
                    break if $archipelago.client_connect_status == Archipelago::ConnectStatus::DISCONNECTED
                end
            end
        end

        $receiveditems_index = 0
        $archipelago.add_listener("ReceivedItems") do |msg|
            item_counter = msg["index"]
            msg["items"].each do |item|
                if $receiveditems_index <= item_counter
                    unhandled_items.push([item["item"], item["player"]])
                    $receiveditems_index += 1
                end
                item_counter += 1
            end
        end

        $archipelago.add_listener("Bounced") do |msg|
            if $ap_death_link_enabled && msg["tags"] && msg["tags"].include?("DeathLink") &&
               msg["data"] && msg["data"]["source"] != $archipelago.connect_info["name"]
                $ap_pending_deathlinks.push(true)
            end
        end

        $archipelago.add_listener("Bounced") do |msg|
            if $ringlink_enabled && msg["tags"] && msg["tags"].include?("RingLink") &&
               msg["data"].is_a?(Hash) && msg["data"]["source"] != $ringlink_uuid &&
               msg["data"]["amount"].is_a?(Numeric)
                $ap_pending_ringlink.push(msg["data"]["amount"])
            end
        end
    end

    module Cache
        def self.custom(filename)
            load_bitmap("Custom/Graphics/", filename)
        end
    end

    module DataManager
        def self.make_save_contents
            contents = {}
            contents[:system]        = $game_system
            contents[:timer]         = $game_timer
            contents[:message]       = $game_message
            contents[:switches]      = $game_switches
            contents[:variables]     = $game_variables
            contents[:self_switches] = $game_self_switches
            contents[:actors]        = $game_actors
            contents[:party]         = $game_party
            contents[:troop]         = $game_troop
            contents[:map]           = $game_map
            contents[:player]        = $game_player
            contents[:AP_connect_info] = $archipelago.connect_info if $load_autoconnect
            contents[:AP_receiveditems_index] = $receiveditems_index
            contents[:AP_progressive_counts] = $progressive_counts
            contents[:AP_checked_locations] = $ap_checked_locations
            contents[:AP_vanilla] = $ap_vanilla ? true : false
            contents
        end

        def self.extract_save_contents(contents)
            $game_system        = contents[:system]
            $game_timer         = contents[:timer]
            $game_message       = contents[:message]
            $game_switches      = contents[:switches]
            $game_variables     = contents[:variables]
            $game_self_switches = contents[:self_switches]
            $game_actors        = contents[:actors]
            $game_party         = contents[:party]
            $game_troop         = contents[:troop]
            $game_map           = contents[:map]
            $game_player        = contents[:player]
            $ap_vanilla = contents[:AP_vanilla] ? true : false
            unless $ap_vanilla
                auto_meet_red_hood = defined?($ap_auto_meet_red_hood) ? $ap_auto_meet_red_hood : true
                if auto_meet_red_hood
                    $game_switches[178] = true
                    $game_variables[9] = [$game_variables[9].to_i, 1].max
                end
                if !defined?($ap_skip_vernai_meetings) || $ap_skip_vernai_meetings
                    $game_variables[97] = [$game_variables[97].to_i, 2].max
                end
                $game_variables[88] = [$game_variables[88].to_i, 2].max
                if $load_autoconnect
                    if contents[:AP_connect_info]
                        $archipelago.connect_info = contents[:AP_connect_info]
                        config_path = File.join(Dir.pwd, "archipelago.json")
                        if File.exist?(config_path)
                            config = JSON.parse(File.read(config_path))
                            $archipelago.connect_info["hostname"] = config["hostname"] unless config["hostname"].to_s.empty?
                            $archipelago.connect_info["port"] = config["port"].to_i unless config["port"].to_s.empty?
                        end
                    end
                    if $archipelago.connect_info["hostname"].to_s.empty? ||
                       $archipelago.connect_info["port"].to_i <= 0 ||
                       $archipelago.connect_info["name"].to_s.empty?
                        get_connect_details
                    end
                end
                $receiveditems_index = contents[:AP_receiveditems_index]
                $progressive_counts = contents[:AP_progressive_counts]
                $ap_checked_locations = contents[:AP_checked_locations] if contents[:AP_checked_locations]
            end
        end

        def self.load_game(index)
            load_game_without_rescue(index)
            $archipelago.connect if $load_autoconnect && !$ap_vanilla
        rescue
            false
        end

        class << self
            alias bs2r_setup_new_game setup_new_game
            def setup_new_game
                bs2r_setup_new_game
                $ap_vanilla = $ap_title_vanilla ? true : false
                return if $ap_vanilla
                auto_meet_red_hood = defined?($ap_auto_meet_red_hood) ? $ap_auto_meet_red_hood : true
                if auto_meet_red_hood
                    $game_switches[178] = true
                    $game_variables[9] = [$game_variables[9].to_i, 1].max
                end
                if !defined?($ap_skip_vernai_meetings) || $ap_skip_vernai_meetings
                    $game_variables[97] = [$game_variables[97].to_i, 2].max
                end
                $game_variables[88] = [$game_variables[88].to_i, 2].max
            end
        end
    end

    module Scene_Title_Disconnect
        def start
            if $ap_returning_from_connect_form
                $ap_returning_from_connect_form = false
            else
                $archipelago.disconnect if $archipelago
                restart_archipelago
            end
            super
        end
    end
    Scene_Title.prepend(Scene_Title_Disconnect)

    $ringlink_uuid = rand(2**48)

    module RingLink_Methods
        def gain_gold(amount)
            before = @gold
            super(amount)
            bs2_ringlink_note(@gold - before)
        end

        def gain_gold_ringlink(amount)
            @gold = [[@gold + amount, 0].max, max_gold].min
        end

        def bs2_ringlink_note(delta)
            return if delta == 0
            return if $ap_vanilla
            return unless $ringlink_enabled
            return if $ap_giving || $ap_ringlink_mute
            return if BS2Randomizer.in_endless_floor?
            return unless $archipelago && $archipelago.client_connect_status == Archipelago::ConnectStatus::CONNECTED
            $ringlink_outbox += delta
        end
    end
    Game_Party.prepend(RingLink_Methods)

    module RingLink_SceneMap
        def update
            super
            bs2_ringlink_tick
        end

        def bs2_ringlink_tick
            return if $ap_vanilla
            return unless $ringlink_enabled && $archipelago
            unless $archipelago.client_connect_status == Archipelago::ConnectStatus::CONNECTED
                $ringlink_outbox = 0
                return
            end

            now = Time.now
            if now - $ringlink_last_flush >= 1.0
                $ringlink_last_flush = now
                rate = [$ringlink_gold_per_ring.to_i, 1].max
                rings = ($ringlink_outbox.to_f / rate).truncate
                if rings != 0
                    $ringlink_outbox -= rings * rate
                    packet = [{
                        cmd: "Bounce",
                        tags: ["RingLink"],
                        data: {time: now.to_f, source: $ringlink_uuid, amount: rings},
                    }].to_json
                    begin
                        $archipelago.client_socket.send(packet)
                    rescue StandardError => e
                        puts "[Archipelago_Combined] RingLink send failed: #{e.message}"
                    end
                end
            end

            return if $ap_pending_ringlink.empty?
            return if BS2Randomizer.in_endless_floor?
            return unless $game_party
            total_rings = 0
            until $ap_pending_ringlink.empty?
                total_rings += ($ap_pending_ringlink.pop(true) rescue 0)
            end
            gold = (total_rings * $ringlink_gold_per_ring).round
            return if gold == 0
            $game_party.gain_gold_ringlink(gold)
            ArchipelagoLocations.log_ap_activity("RINGLINK: #{gold > 0 ? '+' : ''}#{gold} gold")
        end
    end
    Scene_Map.prepend(RingLink_SceneMap)

    module BS2_FogReturn_SceneMap
        def update
            super
            dest = $ap_pending_fog_return
            return unless dest
            return if $game_message.busy? || $game_message.visible
            return if $game_player.transfer? || $game_map.interpreter.running?
            $ap_pending_fog_return = nil
            $game_player.reserve_transfer(*dest)
        end
    end
    Scene_Map.prepend(BS2_FogReturn_SceneMap)

$ap_vanilla = false if $ap_vanilla.nil?
$ap_title_vanilla = false if $ap_title_vanilla.nil?

module BS2VanillaMode
    INSTANCE_GUARDS = [
        [Game_Interpreter, :command_201, :bs2r4_command_201],
        [Game_Interpreter, :command_301, :bs2r4_command_301],
        [Game_Interpreter, :command_126, :bs2r4_command_126],
        [Game_Interpreter, :command_127, :bs2r4_command_127],
        [Game_Interpreter, :command_128, :bs2r4_command_128],
        [Game_Interpreter, :command_121, :bs2r4_command_121],
        [Game_Interpreter, :command_123, :bs2r7_command_123],
        [Game_Interpreter, :command_117, :bs2r6_command_117],
        [Game_Interpreter, :command_302, :bs2r9_command_302],
        [Game_Interpreter, :command_111, :bs2r6_command_111],
        [Game_Interpreter, :command_122, :bs2r8_command_122],
        [Game_Event, :conditions_met?, :bs2r7_conditions_met?],
        [Game_Event, :start, :bs2ap_event_start],
        [Game_Event, :refresh, :bs2r_event_refresh],
        [Scene_Map, :start, :bs2r_scene_map_start],
        [Scene_Shop, :prepare, :bs2r5_prepare],
        [Scene_Shop, :do_buy, :bs2ap_do_buy],
        [Game_Actor, :trade_item_with_party, :bs2ap_trade_item_with_party],
        [Game_Party, :gain_item, :bs2ap_gain_item],
    ]

    def self.install
        INSTANCE_GUARDS.each do |klass, name, original|
            unless klass.method_defined?(original) || klass.private_method_defined?(original)
                puts "[Archipelago_Combined] vanilla guard skipped: #{klass}##{name} (no #{original})"
                next
            end
            modded = klass.instance_method(name)
            vanilla = klass.instance_method(original)
            klass.send(:define_method, name) do |*args, &blk|
                ($ap_vanilla ? vanilla : modded).bind(self).call(*args, &blk)
            end
        end
        singleton = class << BattleManager; self; end
        if singleton.method_defined?(:bs2ap_process_victory)
            modded = singleton.instance_method(:process_victory)
            vanilla = singleton.instance_method(:bs2ap_process_victory)
            singleton.send(:define_method, :process_victory) do |*args, &blk|
                ($ap_vanilla ? vanilla : modded).bind(self).call(*args, &blk)
            end
        end
    end
end
BS2VanillaMode.install

module BS2VanillaSceneMap
    def update
        if $ap_vanilla
            bs2r_red_hood_poll_update
        else
            super
        end
    end
end
Scene_Map.prepend(BS2VanillaSceneMap)