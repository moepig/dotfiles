-- Windows 上の WezTerm の設定。
-- WSL 上の tmux で用いていた操作と表示を、WezTerm のタブ、ペイン、タブバーへ対応付ける。
-- 端末画面への描画は行わず、表示はすべてタブバーの領域で行う。

local wezterm = require 'wezterm'
local act = wezterm.action

local config = wezterm.config_builder()


-- ---
-- Palette
-- ---
-- タブバーとペインの区切り線の描画に用いる色。色番号ではなく色の直接の指定を要するため、
-- color_scheme とは別に持つ。
-- 背景色は bar_bg、tab_bg と list_bg、hover_bg、active_bg の順に明るく、いずれも color_scheme が
-- 定める端末画面の背景色より明るい。タブバーを端末画面より明るい面とすることで、タブバーの
-- 領域と端末画面との境目を明度の差で示す。
-- bar_bg は、タブバーの地である。タブの間、およびタブ、ペイン一覧、接続先の一覧の間に覗く。
-- tab_bg はタブが、list_bg はペイン一覧が占める領域へ敷く背景色であり、bar_bg より明るいことで
-- 領域の範囲を示す。
-- active_bg は、ペイン一覧のアクティブなペインへ敷く背景色である。
-- on_fill は、接続先の色で塗った背景の上に置く文字色である。
-- dim は、アクティブでない項目の文字と区切りに用いる文字色であり、tab_bg と list_bg の上で
-- fg より弱く読める明度を持つ。
-- split は、ペインの区切り線の色である。
local palette = {
    bar_bg = '#343a46',
    tab_bg = '#434a58',
    list_bg = '#434a58',
    hover_bg = '#525b6c',
    active_bg = '#5a6376',
    fg = '#dcdfe4',
    on_fill = '#21252b',
    dim = '#98a0b0',
    accent = '#c678dd',
    notification = '#e06c75',
    split = '#454b57',
}


-- ---
-- Exec domains
-- ---
-- PowerShell を起動するドメイン。exec domain は、そのドメインで起動する SpawnCommand を受け取り、
-- 置き換えたものを返す関数を伴うドメインである。
-- local ドメインと分けて持つのは、ペインの種別の判別とセッションの復元が、いずれもペインの属する
-- ドメイン名から起動するプログラムを定めるためである。local ドメインの既定は cmd.exe であり、
-- PowerShell を local ドメインへ置くと Command Prompt のペインと区別できない。
config.exec_domains = {
    wezterm.exec_domain('PowerShell', function(cmd)
        cmd.args = { 'powershell.exe', '-NoLogo' }
        return cmd
    end),
}


-- ---
-- Working directory
-- ---
-- 起動時、および新規のタブとペインのカレントディレクトリ。
-- ペインは分割元のカレントディレクトリを引き継ぎ、タブはドメインのホームディレクトリで開く。
-- 分割が同じ作業の続きであるのに対し、タブの新規作成は別の作業の始まりであるためである。
-- WezTerm は分割元のペインのカレントディレクトリを引き継ぎ、それが不明な場合にドメインの
-- default_cwd を、default_cwd も無い場合に Windows のホームディレクトリを用いる。
-- 分割元のカレントディレクトリは、シェルが OSC 7 で通知した値、または Windows 側のペインの
-- プロセスから得る。OSC 7 の通知は、WSL のペインではシェルの初期設定が、Command Prompt の
-- ペインでは set_environment_variables の prompt が行う。
-- 引き継ぎは default_cwd より優先されるため、タブの新規作成は SpawnCommand の cwd で
-- ホームディレクトリを明示する。cwd は引き継ぎより優先される。
-- 起動時は引き継ぐ先が無いため、WSL のドメインの default_cwd へ WSL 上のホームディレクトリを
-- 置く。置かない場合、WSL のペインは Windows のホームディレクトリで開き、WSL からは
-- /mnt/c/Users/<ユーザー名> として見える。
-- ドメインを問わず用いられる config.default_cwd は置かない。Windows 側のペインを WSL 上の
-- パスで起動することになるためである。
-- 対象のディストリビューションは profile 間で共通であるため、静的に定義する。
-- wezterm.default_wsl_domains() は設定の評価ごとに wsl.exe を起動する。WezTerm は 1 プロセスでも設定を複数回評価するため、Windows Terminal が既定のコンソールホストである環境では一時的なウィンドウが繰り返し表示される。
-- https://wezterm.org/config/lua/wezterm/default_wsl_domains.html
-- 「Computes a list of WslDomain objects, each one representing an installed WSL distribution」
config.wsl_domains = {
    {
        name = 'WSL:Ubuntu-24.04',
        distribution = 'Ubuntu-24.04',
        default_cwd = '~',
    },
}

-- ドメインのホームディレクトリを返す。新規のタブは、この位置で開く。
-- WSL のドメインのペインは WSL 上で動くため、Windows のホームディレクトリではなく WSL 上の
-- ホームディレクトリを返す。~ は、WezTerm が --cd へ渡す先の wsl.exe が WSL 上のホーム
-- ディレクトリとして解釈する。
-- domain: ドメイン名
-- 戻り値: パス
local function home_of(domain)
    if domain:match('^WSL:') then
        return '~'
    end
    return wezterm.home_dir
end


-- ---
-- Spawn targets
-- ---
-- 起動可能な接続先と表示属性の一覧。
-- 配列の位置を接続先の選択番号とし、domain は一意なドメイン名を保持する。
-- すべての接続先へ domain を明示し、default_domain による補完を使用しない。
-- color と dim_color は同じ色相とし、dim_color は非アクティブ表示用に彩度を下げる。
local spawn_targets = {
    {
        label = 'WSL: Ubuntu-24.04',
        short = 'WSL',
        color = '#98c379',
        dim_color = '#76936c',
        domain = 'WSL:Ubuntu-24.04',
    },
    {
        label = 'PowerShell',
        short = 'PS',
        color = '#61afef',
        dim_color = '#5587b3',
        domain = 'PowerShell',
    },
    {
        label = 'Command Prompt',
        short = 'CMD',
        color = '#e5c07b',
        dim_color = '#a4916d',
        domain = 'local',
    },
}

-- 定義のないドメインに用いる表示属性。接続先を表す色相を持たない。
local unknown_target = {
    short = '-',
    color = palette.dim,
    dim_color = palette.dim,
}

-- 接続先の定義から、そのドメインの既定プログラムをホームディレクトリで起動する SpawnCommand を返す。
-- target: spawn_targets の要素
-- 戻り値: SpawnCommand
local function spawn_command(target)
    return {
        label = target.label,
        domain = { DomainName = target.domain },
        cwd = home_of(target.domain),
    }
end


-- ---
-- Default domain
-- ---
-- 起動時、およびタブとペインの新規作成時に接続するドメイン名。
-- WSL ドメイン名は "WSL:" とディストリビューション名から成る。
config.default_domain = spawn_targets[1].domain


-- ---
-- Default program
-- ---
-- local ドメインで、起動するプログラムの指定が無い場合に起動するもの。
-- ペインの分割とセッションの復元は、起動するプログラムをドメインの既定に委ねるため、
-- WezTerm の定める既定に依らず明示する。
config.default_prog = { 'cmd.exe' }


-- ---
-- Environment variables
-- ---
-- local ドメインと exec domain で起動するプログラムへ渡す環境変数。WSL のドメインへは渡らない。
-- prompt は cmd.exe がプロンプトの書式として読む環境変数であり、他のシェルは読まない。
-- 書式の先頭に OSC 7 を置き、カレントディレクトリを URL として WezTerm へ通知する。
-- $E が ESC、$P がカレントディレクトリ、$G が > を表す。
-- https://wezterm.org/shell-integration.html
-- 「cmd.exe doesn't allow a lot of flexibility in configuring the prompt, but fortunately it does
-- allow for emitting escape sequences. You can use the set_environment_variables configuration to
-- pre-configure the prompt environment in your .wezterm.lua」
config.set_environment_variables = {
    prompt = '$E]7;file://localhost/$P$E\\$P$G ',
}


-- ---
-- Launch menu
-- ---
-- 起動する接続先とプログラムの一覧。タブバーの新規タブボタンの左クリックと右クリック、および Alt+Shift+w で開く。
config.launch_menu = {}
for _, target in ipairs(spawn_targets) do
    table.insert(config.launch_menu, spawn_command(target))
end

wezterm.on('new-tab-button-click', function(window, pane, button)
    if button == 'Left' then
        window:perform_action(act.ShowLauncherArgs { flags = 'LAUNCH_MENU_ITEMS|DOMAINS' }, pane)
        return false
    end
end)


-- ---
-- Font
-- ---
-- Consolas に含まれない字形は BIZ UDGothic へ退避する。
-- font_size はポイント単位であり、ピクセル数への変換にはディスプレイの DPI を用いる。
config.font = wezterm.font_with_fallback { 'Consolas', 'BIZ UDGothic' }
config.font_size = 10.0

-- グリフのラスタライズの方法。WezTerm は DirectWrite ではなく FreeType でラスタライズするため、
-- Windows の他のプログラムの既定である ClearType とは異なる見えかたとなる。
-- load_target の Light は、ヒンティングによる字形の変形を縦方向のみに限る。render_target の
-- HorizontalLcd は、横に並ぶ RGB のサブピクセルを単位として濃度を求める。2 つの組み合わせが
-- ClearType に最も近い。
-- HorizontalLcd はサブピクセルごとに背景色と合成するため、背景が不透明であることを要する。
config.freetype_load_target = 'Light'
config.freetype_render_target = 'HorizontalLcd'

config.color_scheme = 'OneHalfDark'

-- ANSI の bright black (色番号 8) は、通常時とコピーモードの背景上で読める灰色とする。
local bright_colors = wezterm.color.get_builtin_schemes()[config.color_scheme].brights
bright_colors[1] = '#98a0b0'

-- コピーモードでは端末の背景だけを紫寄りに変え、配色の明度と他の色を保つ。
local copy_mode_scheme = config.color_scheme .. ' Copy Mode'
local copy_mode_colors = wezterm.color.get_builtin_schemes()[config.color_scheme]
copy_mode_colors.background = '#302938'
config.color_schemes = { [copy_mode_scheme] = copy_mode_colors }


-- ---
-- Window appearance
-- ---
-- 背景は不透明とする。1.0 未満の不透明度と、それを前提とする win32_system_backdrop の Acrylic は、
-- 背後のウィンドウとデスクトップの色を映して画面全体の明度を上げ、
-- color_scheme が定める色より明るく見せるためである。
config.window_background_opacity = 1.0

-- スクロールバーは右側の padding 全体を占めるため、既定の 1 cell から 2 cell へ広げる。
-- https://wezterm.org/config/lua/config/window_padding.html
-- 「the value you set for right will control the width of the scrollbar」
config.window_padding = {
    left = '1cell',
    right = '2cell',
    top = '0.5cell',
    bottom = '0.5cell',
}


-- ---
-- Window size
-- ---
-- 起動時のウィンドウの大きさ。WezTerm の既定である 80 桁 24 行の 2.5 倍とする。
config.initial_cols = 200
config.initial_rows = 60


-- ---
-- Scrollback
-- ---
-- アクティブなペインのスクロールバック全体に対する viewport の位置と範囲をウィンドウ右端へ表示する。
config.enable_scroll_bar = true


-- ---
-- Leader
-- ---
-- tmux の prefix と同じ Ctrl+a。
-- tmux の prefix は次の入力を無期限に待つが、WezTerm は待ち時間の指定を要する。
config.leader = { key = 'a', mods = 'CTRL', timeout_milliseconds = 2000 }


-- ---
-- Key help
-- ---
-- Alt+h で開くキー割り当ての一覧。tmux の list-keys に対応する。
-- 内容は config.keys とは独立に持つため、キー割り当てを変えた場合は双方を更新すること。
-- section を持つ要素は見出しであり、key と desc を持つ要素は 1 件のキー割り当てである。
local key_help = {
    { section = 'Help' },
    { key = 'Alt+h', desc = 'この一覧' },
    { section = 'Leader' },
    { key = 'Ctrl+a', desc = 'leader' },
    { key = 'Ctrl+a Ctrl+a', desc = 'Ctrl+a を接続先へ送る' },
    { key = 'Ctrl+a r', desc = '設定の再読み込み' },
    { key = 'Ctrl+a s', desc = 'セッションの保存' },
    { section = 'Clipboard' },
    { key = 'Ctrl+v', desc = '貼り付け' },
    { key = '右クリック', desc = '貼り付け' },
    { section = 'Tab' },
    { key = 'Alt+w', desc = 'タブの新規作成' },
    { key = 'Alt+1 Alt+2 Alt+3', desc = '接続先を指定したタブの新規作成' },
    { key = 'Alt+Shift+w', desc = 'launch menu を開く' },
    { key = 'Alt+d', desc = 'タブを閉じる。確認を求める' },
    { key = 'Shift+Left Shift+Right', desc = '前後のタブへ移動' },
    { section = 'Pane' },
    { key = 'Alt+\\', desc = 'ペインを左右へ分割' },
    { key = 'Alt+-', desc = 'ペインを上下へ分割' },
    { key = 'Alt+方向キー', desc = '隣のペインへ移動。端では折り返さない' },
    { key = 'Alt+z', desc = 'ペインのズームの切り替え' },
    { key = 'Alt+[ Alt+]', desc = 'ペインの幅を 5 桁ずつ増減' },
    { key = 'Alt+PageUp Alt+PageDown', desc = 'ペインの高さを 5 行ずつ増減' },
    { key = 'Alt+Delete', desc = 'ペインを閉じる。確認は求めない' },
    { section = 'Scrollback' },
    { key = 'Shift+PageUp Shift+PageDown', desc = '1 ページずつスクロール' },
    { section = 'Copy mode' },
    { key = 'Alt+a', desc = 'コピーモードへ入る' },
    { key = 'PageUp PageDown', desc = '1 ページずつ移動。コピーモード中のみ' },
    { key = 'y Enter', desc = 'コピーして抜ける。コピーモード中のみ' },
}

-- キーの欄に与える桁数。key_help のどの key よりも広い。
local key_help_width = 26

-- key_help から InputSelector の choices を組み立てる。
-- 戻り値: choices。並びは key_help と同じである
local function key_help_choices()
    local choices = {}
    for _, entry in ipairs(key_help) do
        local label
        if entry.section ~= nil then
            label = wezterm.format {
                { Foreground = { Color = palette.accent } },
                { Attribute = { Intensity = 'Bold' } },
                { Text = entry.section },
            }
        else
            label = wezterm.format {
                { Foreground = { Color = palette.fg } },
                { Text = '  ' .. wezterm.pad_right(entry.key, key_help_width) },
                { Foreground = { Color = palette.dim } },
                { Text = entry.desc },
            }
        end
        table.insert(choices, { label = label })
    end
    return choices
end


-- ---
-- Path
-- ---

-- / または \ で区切られたパスの末尾の要素を返す。
-- path: 末尾に区切りを含んでもよいパス
-- 戻り値: 末尾の要素。要素が 1 つも無い場合は nil
local function base_name(path)
    return path:match('([^/\\]+)[/\\]*$')
end

-- ---
-- Pane state
-- ---
-- ペインの状態は cwd、title、domain を持つ表で表す。
--   cwd: カレントディレクトリのパス。得られない場合は nil
--   title: ペインのタイトル
--   domain: 接続先のドメイン名

-- Url オブジェクトからデコード済みのファイルパスを取り出す。
-- cwd: Url オブジェクトまたは nil
-- 戻り値: file_path。cwd が nil の場合は nil
local function cwd_path(cwd)
    return cwd and cwd.file_path
end

-- WSL のペインを分割する際のカレントディレクトリを返す。
-- pane: 分割元の Pane
-- 戻り値: WSL 上のパス。WSL 上のパスを取得できない場合は "~"
local function wsl_split_cwd(pane)
    local cwd = cwd_path(pane:get_current_working_dir())
    if cwd == nil or cwd:match('^/?%a:[/\\]') or cwd:match('^[/\\][/\\]') then
        return '~'
    end
    return cwd
end

-- 分割元のドメインとカレントディレクトリを用いるペイン分割のキー割り当てを返す。
-- direction: 分割先の方向
-- 戻り値: KeyAssignment
local function split_pane(direction)
    return wezterm.action_callback(function(window, pane)
        local command = { domain = 'CurrentPaneDomain' }
        if pane:get_domain_name():match('^WSL:') then
            command.cwd = wsl_split_cwd(pane)
        end
        window:perform_action(act.SplitPane { direction = direction, command = command }, pane)
    end)
end

-- PaneInformation から表示に用いる値を取り出す。
-- pane: PaneInformation
-- 戻り値: ペインの状態
local function state_of_info(pane)
    return {
        cwd = cwd_path(pane.current_working_dir),
        title = pane.title,
        domain = pane.domain_name,
    }
end

-- Pane から表示に用いる値を取り出す。
-- pane: Pane
-- 戻り値: ペインの状態
local function state_of_pane(pane)
    return {
        cwd = cwd_path(pane:get_current_working_dir()),
        title = pane:get_title(),
        domain = pane:get_domain_name(),
    }
end

-- ペインのカレントディレクトリ名を表す文字列を返す。
-- state: ペインの状態
-- 戻り値: 表示する文字列。カレントディレクトリが得られない場合はペインのタイトル。
--         いずれも得られない場合は "-"
local function cwd_label(state)
    if state.cwd ~= nil then
        local label = base_name(state.cwd)
        if label ~= nil then
            return label
        end
    end
    if state.title ~= nil and state.title ~= '' then
        return state.title
    end
    return '-'
end


-- ---
-- Pane kind
-- ---

-- 一意なドメイン名をキーとして spawn_targets の要素を保持する表。
local targets_by_domain = {}
for _, target in ipairs(spawn_targets) do
    targets_by_domain[target.domain] = target
end

-- ペインの接続先に対応する spawn_targets の要素を返す。
-- state: ペインの状態
-- 戻り値: spawn_targets の要素。ドメイン名がいずれの接続先とも一致しない場合は unknown_target
local function target_of(state)
    return targets_by_domain[state.domain] or unknown_target
end


-- ---
-- Key bindings
-- ---
-- 既定のキー割り当ては残し、tmux から移す分と接続先を指定する分のみを上書きする。
config.keys = {
    -- Leader
    -- 二度押しで Ctrl+a 自体を WSL 側へ送る。tmux の send-prefix に相当する。
    { key = 'a', mods = 'LEADER|CTRL', action = act.SendKey { key = 'a', mods = 'CTRL' } },
    -- 設定の再読み込み。WezTerm は設定ファイルの変更を自動で検知するため、明示的に行う手段として置く。
    { key = 'r', mods = 'LEADER', action = act.ReloadConfiguration },

    -- Clipboard
    { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },

    -- Key help
    -- キー割り当ての一覧。InputSelector は選択のための UI であるが、選択して閉じる以外の動作を
    -- 与えないことで一覧の表示に用いる。alphabet を空とし、項目へ選択用の文字を付けない。
    {
        key = 'h',
        mods = 'ALT',
        action = act.InputSelector {
            title = 'キー割り当ての一覧',
            description = 'Esc で閉じる',
            choices = key_help_choices(),
            alphabet = '',
            fuzzy = false,
            action = wezterm.action_callback(function() end),
        },
    },

    -- Launch menu
    -- 接続先を選んでタブを開く。列挙する対象は launch_menu の項目と接続先のドメインに限る。
    -- key_map_preference の既定は Mapped であり、key はキーの位置ではなく入力される文字を指す。
    -- SHIFT を伴うため、指定する文字は大文字である。
    {
        key = 'W',
        mods = 'ALT|SHIFT',
        action = act.ShowLauncherArgs { flags = 'LAUNCH_MENU_ITEMS|DOMAINS' },
    },

    -- Tab
    -- tmux の window に対応する。
    -- 新規作成は、アクティブなペインのカレントディレクトリを引き継がず、ドメインの
    -- ホームディレクトリで開く。cwd の指定を要するため、SpawnTab ではなく
    -- SpawnCommandInNewTab を用いる。接続先はアクティブなペインと同じであり、
    -- cwd もそのペインのドメインから引く。
    {
        key = 'w',
        mods = 'ALT',
        action = wezterm.action_callback(function(window, pane)
            window:perform_action(
                act.SpawnCommandInNewTab {
                    domain = 'CurrentPaneDomain',
                    cwd = home_of(pane:get_domain_name()),
                },
                pane
            )
        end),
    },
    { key = 'd', mods = 'ALT', action = act.CloseCurrentTab { confirm = true } },
    { key = 'RightArrow', mods = 'SHIFT', action = act.ActivateTabRelative(1) },
    { key = 'LeftArrow', mods = 'SHIFT', action = act.ActivateTabRelative(-1) },

    -- Pane splitting
    -- 分割元のドメインとカレントディレクトリを引き継ぐ。WSL のペインが Windows 上のパスを返す場合は、WSL 上のホームディレクトリを用いる。起動するプログラムはドメインの既定である。
    {
        key = '\\',
        mods = 'ALT',
        action = split_pane('Right'),
    },
    {
        key = '-',
        mods = 'ALT',
        action = split_pane('Down'),
    },

    -- Pane deletion
    -- タブとは異なり確認を求めない。閉じる対象がタブ全体ではなくペイン 1 つに限られるためである。
    { key = 'Delete', mods = 'ALT', action = act.CloseCurrentPane { confirm = false } },

    -- Pane zoom
    { key = 'z', mods = 'ALT', action = act.TogglePaneZoomState },

    -- Pane navigation
    -- ActivatePaneDirection は端のペインで折り返さない。tmux 側の pane_at_* による分岐と同じ挙動である。
    { key = 'UpArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Up' },
    { key = 'DownArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Down' },
    { key = 'LeftArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Left' },
    { key = 'RightArrow', mods = 'ALT', action = act.ActivatePaneDirection 'Right' },

    -- Pane resize
    { key = ']', mods = 'ALT', action = act.AdjustPaneSize { 'Right', 5 } },
    { key = '[', mods = 'ALT', action = act.AdjustPaneSize { 'Left', 5 } },
    { key = 'PageUp', mods = 'ALT', action = act.AdjustPaneSize { 'Up', 5 } },
    { key = 'PageDown', mods = 'ALT', action = act.AdjustPaneSize { 'Down', 5 } },

    -- 修飾キーなしのページキーは接続先へ渡し、Shift 付きではスクロールする。
    -- コピーモードのキーテーブルは別に適用される。
    { key = 'PageUp', mods = 'NONE', action = act.DisableDefaultAssignment },
    { key = 'PageDown', mods = 'NONE', action = act.DisableDefaultAssignment },
    { key = 'PageUp', mods = 'SHIFT', action = act.ScrollByPage(-1) },
    { key = 'PageDown', mods = 'SHIFT', action = act.ScrollByPage(1) },

    -- Copy mode
    { key = 'a', mods = 'ALT', action = act.ActivateCopyMode },
}

-- 接続先を指定したタブの新規作成。Alt+1 から Alt+3 が spawn_targets の並び順に対応する。
for i, target in ipairs(spawn_targets) do
    table.insert(config.keys, {
        key = tostring(i),
        mods = 'ALT',
        action = act.SpawnCommandInNewTab(spawn_command(target)),
    })
end


-- ---
-- Mouse bindings
-- ---
-- 右クリックで Windows のクリップボードから貼り付ける。
config.mouse_bindings = {
    {
        event = { Down = { streak = 1, button = 'Right' } },
        mods = 'NONE',
        action = act.PasteFrom 'Clipboard',
    },
}

for _, mods in ipairs { 'NONE', 'SHIFT' } do
    for streak = 1, 3 do
        local complete_selection = streak == 1
            and act.CompleteSelectionOrOpenLinkAtMouseCursor 'ClipboardAndPrimarySelection'
            or act.CompleteSelection 'ClipboardAndPrimarySelection'
        table.insert(config.mouse_bindings, {
            event = { Up = { streak = streak, button = 'Left' } },
            mods = mods,
            action = wezterm.action_callback(function(window, pane)
                local has_selection = window:get_selection_text_for_pane(pane) ~= ''
                window:perform_action(complete_selection, pane)
                if has_selection then
                    window:perform_action(act.EmitEvent 'copy-finished', pane)
                end
            end),
        })
    end
end


-- ---
-- Copy mode
-- ---
-- WezTerm の copy_mode キーテーブルは vi のキー操作を既定に持つ。tmux の mode-keys vi に対応する。
-- y はコピーして抜ける動作を既定に持つが、Enter は次行の行頭への移動である。
-- tmux は双方をコピーへ割り当てていたため、既定のキーテーブルを取り出して y と Enter を同じ動作へ差し替える。
-- コピー先は Windows のクリップボードであり、tmux が WSL 上で行っていた clip.exe への受け渡しは要さない。
-- コピーの後に copy-finished イベントを発生させ、タブバーへ完了を通知する。
-- wezterm.gui は multiplexer サーバ側では nil であるため、存在を確かめてから参照する。
local copy_mode = nil
if wezterm.gui then
    copy_mode = wezterm.gui.default_key_tables().copy_mode
    local copy_and_close = act.Multiple {
        { CopyTo = 'ClipboardAndPrimarySelection' },
        act.EmitEvent 'copy-finished',
        { CopyMode = 'MoveToScrollbackBottom' },
        { CopyMode = 'Close' },
    }
    for _, key in ipairs { 'y', 'Enter' } do
        table.insert(copy_mode, {
            key = key,
            mods = 'NONE',
            action = copy_and_close,
        })
    end
end

config.key_tables = {
    copy_mode = copy_mode,
}


-- ---
-- Tab bar
-- ---
-- tmux の status line に対応する。位置は status-position top に合わせて上端とし、
-- タブが 1 つのときも隠さないことで、tmux の常時表示と同じ見えかたにする。
-- 右端のペイン一覧と接続先の一覧を等幅で並べるため、fancy tab bar ではなく retro tab bar を用いる。
-- retro tab bar は端末の 1 行として描かれるため、縦幅は端末のフォントの大きさが定める。
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = false
config.tab_max_width = 28

-- タブの背景色と文字色は format-tab-title が返す書式が定めるため、active_tab と inactive_tab は
-- 書式を組み立てられない場合の値として置く。
config.colors = {
    brights = bright_colors,
    scrollbar_thumb = palette.active_bg,
    tab_bar = {
        background = palette.bar_bg,
        active_tab = { bg_color = palette.tab_bg, fg_color = palette.fg, intensity = 'Bold' },
        inactive_tab = { bg_color = palette.tab_bg, fg_color = palette.fg },
        inactive_tab_hover = { bg_color = palette.hover_bg, fg_color = palette.fg },
        new_tab = { bg_color = palette.bar_bg, fg_color = palette.dim },
        new_tab_hover = { bg_color = palette.hover_bg, fg_color = palette.fg },
    },
}


-- ---
-- Pane notifications
-- ---

-- ペイン ID ごとの BEL の通知。temporary が true の通知は時間で消え、それ以外はペインの選択で消える。設定の再読み込みで失われる。
local pane_notifications = {}

-- フォーカス中のペインに届いた通知を表示する秒数。
local pane_notification_seconds = 3

-- 閉じたペインとフォーカス中のペインの通知を消す。
-- window: Window
-- pane: アクティブなペインの Pane
local function clear_pane_notifications(window, pane)
    local focused_id = window:is_focused() and pane:pane_id() or nil
    for pane_id, notification in pairs(pane_notifications) do
        if wezterm.mux.get_pane(pane_id) == nil
            or (pane_id == focused_id and not notification.temporary) then
            pane_notifications[pane_id] = nil
        end
    end
end


-- ---
-- Tab title
-- ---
-- カレントディレクトリ名を置き、接続先の種別はその色で表す。アクティブなタブは接続先の色を背景へ、他のタブは文字へ置き、両者を塗り分けで隔てる。明度を落としたタブを作らないことで、どのタブのカレントディレクトリ名も同じ読みやすさとする。配下のいずれかのペインに通知があれば、名前の前に ! を表示する。
-- カレントディレクトリ名は tmux の automatic-rename-format "#{b:pane_current_path}" に対応する。
wezterm.on('format-tab-title', function(tab, tabs, panes, conf, hover, max_width)
    local state = state_of_info(tab.active_pane)
    local target = target_of(state)
    local has_notification = false
    for _, pane in ipairs(tab.panes) do
        if pane_notifications[pane.pane_id] ~= nil then
            has_notification = true
            break
        end
    end
    local marker = has_notification and '! ' or ''
    -- タブの左と名前の左右の空白、および通知マークを差し引いた幅へ収める。
    local title = wezterm.truncate_right(cwd_label(state), math.max(max_width - 3 - #marker, 0))

    -- アクティブなタブは接続先の色を背景色とし、文字色を暗い側とする。アクティブでないタブは
    -- タブの領域の色を背景色とし、接続先の色を文字色とする。マウスが乗っているタブは背景色のみを変える。
    local bg = palette.tab_bg
    local fg = target.color
    if tab.is_active then
        bg = target.color
        fg = palette.on_fill
    elseif hover then
        bg = palette.hover_bg
    end

    return {
        -- タブの左へタブバーの地を 1 文字分覗かせ、隣のタブおよびタブバーの左端と隔てる。
        { Background = { Color = palette.bar_bg } },
        { Text = ' ' },
        { Background = { Color = bg } },
        { Attribute = { Intensity = tab.is_active and 'Bold' or 'Normal' } },
        { Foreground = { Color = fg } },
        { Text = ' ' },
        { Background = { Color = has_notification and palette.notification or bg } },
        { Foreground = { Color = has_notification and palette.on_fill or fg } },
        { Attribute = { Intensity = has_notification and 'Bold' or (tab.is_active and 'Bold' or 'Normal') } },
        { Text = marker },
        { Background = { Color = bg } },
        { Foreground = { Color = fg } },
        { Attribute = { Intensity = tab.is_active and 'Bold' or 'Normal' } },
        { Text = title .. ' ' },
    }
end)


-- ---
-- Git branch
-- ---
-- ブランチ名は、カレントディレクトリから遡って見つけた .git の HEAD から読む。WezTerm は
-- Git の状態を持たず、外部のコマンドを起動せずに得られるのがファイルの内容に限るためである。

-- ブランチ名を調べた結果を、カレントディレクトリのパスごとに保つ表。
-- 値は、ブランチ名または false を持つ label と、調べた時刻を秒で持つ at の組である。
-- 生存期間は branch_cache_ttl であり、設定の再読み込みで失われる。
local branch_cache = {}

-- branch_cache の値をファイルの再読み込みなしに用いる秒数。
local branch_cache_ttl = 3

-- ブランチ名に与える桁数の上限。
local branch_max_width = 24

-- ファイルの内容を返す。
-- path: ファイルのパス
-- 戻り値: 内容。開けない場合は nil
local function read_file(path)
    local file = io.open(path, 'rb')
    if file == nil then
        return nil
    end
    local content = file:read('*a')
    file:close()
    return content
end

-- ペインのカレントディレクトリを、Windows から開けるパスへ変換する。
-- state: ペインの状態
-- 戻り値: パスと、上位のディレクトリを辿る際の下限となるパス。ドライブのパスではドライブ文字までを、
--         WSL のパスでは UNC の共有名までを下限とする。変換できない場合は nil
local function local_dir(state)
    if state.cwd == nil then
        return nil
    end

    -- Url が返すパスは、ドライブ文字の前に "/" を伴う場合がある。
    local path = state.cwd:gsub('^/(%a:)', '%1'):gsub('/', '\\')
    local drive = path:match('^%a:')
    if drive ~= nil then
        return path, drive
    end

    -- WSL のドメインのペインのパスは WSL 上の位置であり、Windows からは UNC パスで開ける。
    local distro = state.domain ~= nil and state.domain:match('^WSL:(.+)$') or nil
    if distro ~= nil then
        local root = '\\\\wsl.localhost\\' .. distro
        return root .. path, root
    end

    return nil
end

-- ディレクトリの直下の .git が持つ HEAD の内容を返す。
-- dir: ディレクトリのパス
-- root: dir の根のパス
-- 戻り値: HEAD の内容。.git が無い場合と、.git が HEAD を持たない場合は nil
local function head_of(dir, root)
    local git = dir .. '\\.git'

    local content = read_file(git .. '\\HEAD')
    if content ~= nil then
        return content
    end

    -- worktree と submodule の .git はファイルであり、Git のディレクトリの位置を持つ。
    local pointer = read_file(git)
    if pointer == nil then
        return nil
    end
    local gitdir = pointer:match('gitdir:%s*(.-)%s*$')
    if gitdir == nil then
        return nil
    end

    gitdir = gitdir:gsub('/', '\\')
    if gitdir:match('^\\[^\\]') then
        -- WSL のペインの .git が持つ絶対パスは、WSL 上の位置である。
        gitdir = root .. gitdir
    elseif gitdir:match('^%a:') == nil and gitdir:match('^\\\\') == nil then
        gitdir = dir .. '\\' .. gitdir
    end
    return read_file(gitdir .. '\\HEAD')
end

-- HEAD の内容が指すブランチ名を返す。
-- content: HEAD の内容
-- 戻り値: ブランチ名。HEAD がコミットを直接指す場合はコミットハッシュの先頭 7 桁。
--         いずれとしても読めない場合は nil
local function head_label(content)
    local ref = content:match('ref:%s*refs/heads/(%S+)')
    if ref ~= nil then
        return ref
    end
    local sha = content:match('^(%x+)')
    if sha ~= nil then
        return sha:sub(1, 7)
    end
    return nil
end

-- ペインのカレントディレクトリが属する Git リポジトリのブランチ名を返す。
-- カレントディレクトリから根まで遡り、最初に見つかった .git を用いる。
-- state: ペインの状態
-- 戻り値: ブランチ名。リポジトリの外の場合と、カレントディレクトリを Windows から開けない場合は nil
local function branch_of(state)
    local dir, root = local_dir(state)
    if dir == nil then
        return nil
    end

    local now = os.time()
    local cached = branch_cache[dir]
    if cached ~= nil and now - cached.at < branch_cache_ttl then
        return cached.label or nil
    end

    local label = nil
    local at = dir
    while at ~= nil and #at > #root do
        local head = head_of(at, root)
        if head ~= nil then
            label = head_label(head)
            break
        end
        at = at:match('^(.*)\\[^\\]*$')
    end

    branch_cache[dir] = { label = label or false, at = now }
    return label
end


-- ---
-- Status
-- ---
-- tmux の status-format に置いていた表示に対応する。右端へ、通知、コピーモード中の表示、
-- ブランチ名、ペイン一覧、接続先の一覧をこの順で並べる。
-- 左端には何も置かず、タブを左端から並べる。
-- キー割り当ての一覧は常時は置かない。タブバーが 1 行しか無く、ペイン一覧とタブが同じ行を
-- 分け合うためである。一覧の表示は Alt+h が担う。

-- leader を押している間に表示する、leader に続くキーの一覧。
local leader_hint = 'LEADER  Ctrl+a 送出 │ r 設定の再読み込み │ s セッションの保存'

-- 表示している通知。操作の完了を知らせる一時的な表示であり、表示していない場合は nil である。
local notice = nil

-- 通知を表示し続ける秒数。
local notice_seconds = 2

-- 通知を消す予定を見分ける番号。表示のたびに増やす。
local notice_generation = 0

-- 右端の左端に表示する通知を組み立てる。
-- 文字色は、leader に続くキーの一覧と同じく端末の色から採り、接続先を表すどの色とも重ならない。
-- 戻り値: wezterm.format による書式付きの文字列。末尾に、続く表示との間隔を含む。
--         表示している通知が無い場合は空文字列
local function notice_status()
    if notice == nil then
        return ''
    end

    return wezterm.format {
        { Background = { Color = palette.bar_bg } },
        { Attribute = { Intensity = 'Bold' } },
        { Foreground = { AnsiColor = 'Green' } },
        { Text = notice },
        { Attribute = { Intensity = 'Normal' } },
        { Text = '   ' },
    }
end

-- コピーモード中は、ブランチ名の左にモード名を表示する。
-- in_copy_mode: コピーモード中であれば true
-- 戻り値: wezterm.format による書式付きの文字列。通常時は空文字列
local function copy_mode_status(in_copy_mode)
    if not in_copy_mode then
        return ''
    end

    return wezterm.format {
        { Background = { Color = palette.bar_bg } },
        { Text = ' ' },
        { Background = { Color = palette.accent } },
        { Foreground = { Color = palette.on_fill } },
        { Attribute = { Intensity = 'Bold' } },
        { Text = ' COPY MODE ' },
        { Background = { Color = palette.bar_bg } },
        { Attribute = { Intensity = 'Normal' } },
        { Text = '   ' },
    }
end

-- 右端の左端に表示するブランチ名を組み立てる。
-- 対象はアクティブなペインである。文字色はどの接続先の色とも異なる accent とし、
-- ペイン一覧のカレントディレクトリと区別する。
-- tmux の pane-border-format に置いていた表示に対応する。
-- pane: Pane
-- 戻り値: wezterm.format による書式付きの文字列。末尾に、続く表示との間隔を含む。
--         ブランチ名が得られない場合は空文字列
local function branch_status(pane)
    local branch = branch_of(state_of_pane(pane))
    if branch == nil then
        return ''
    end

    return wezterm.format {
        { Background = { Color = palette.bar_bg } },
        { Attribute = { Intensity = 'Bold' } },
        { Foreground = { Color = palette.accent } },
        { Text = wezterm.truncate_right(branch, branch_max_width) },
        { Attribute = { Intensity = 'Normal' } },
        { Text = '   ' },
    }
end

-- 右端に表示するペイン一覧を組み立てる。
-- 対象はアクティブなタブのペインである。ペインごとに、接続先の短縮名と
-- カレントディレクトリ名を並べ、アクティブなペインを明るい背景色、太字、明るい文字色で強調し、
-- ズームしているペインには Z を付ける。
-- 短縮名の文字色は接続先の種別を表し、タブおよび接続先の一覧と同じ色である。
-- アクティブでないペインは、短縮名にもカレントディレクトリ名にも彩度を落とした色を用いる。
-- 通知があるペインは、カレントディレクトリ名の前に ! を表示する。
-- WezTerm はペインごとのヘッダを持たないため、ペインの情報はこの一覧が担う。
-- window: Window
-- 戻り値: wezterm.format による書式付きの文字列。末尾に、続く表示との間隔を含む
local function pane_list(window)
    -- 一覧の占める領域は背景色で示す。領域には、ペインの間の区切りと、ペインごとの左右の
    -- 空白 1 文字分を含む。空白を一覧の両端ではなくペインごとに持たせることで、アクティブな
    -- ペインへ敷く背景色が左右の空白まで届き、かつ一覧の桁数がどのペインをアクティブとするかに
    -- 依らない。
    local items = {}
    local first = true

    for _, info in ipairs(window:active_tab():panes_with_info()) do
        if not first then
            table.insert(items, { Background = { Color = palette.list_bg } })
            table.insert(items, { Foreground = { Color = palette.dim } })
            table.insert(items, { Attribute = { Intensity = 'Normal' } })
            table.insert(items, { Text = '│' })
        end
        first = false

        local state = state_of_pane(info.pane)
        local target = target_of(state)
        local label = cwd_label(state)
        if info.is_zoomed then
            label = label .. ' Z'
        end

        local bg = info.is_active and palette.active_bg or palette.list_bg
        table.insert(items, { Background = { Color = bg } })
        table.insert(items, { Attribute = { Intensity = info.is_active and 'Bold' or 'Normal' } })
        table.insert(items, { Foreground = { Color = info.is_active and target.color or target.dim_color } })
        table.insert(items, { Text = ' ' .. target.short .. ' ' })
        if pane_notifications[info.pane:pane_id()] ~= nil then
            table.insert(items, { Background = { Color = palette.notification } })
            table.insert(items, { Foreground = { Color = palette.on_fill } })
            table.insert(items, { Attribute = { Intensity = 'Bold' } })
            table.insert(items, { Text = '! ' })
            table.insert(items, { Background = { Color = bg } })
            table.insert(items, { Attribute = { Intensity = info.is_active and 'Bold' or 'Normal' } })
        end
        table.insert(items, { Foreground = { Color = info.is_active and palette.fg or palette.dim } })
        table.insert(items, { Text = label .. ' ' })
    end

    -- 一覧の領域を閉じ、続く表示との間に間隔を置く。
    table.insert(items, { Background = { Color = palette.bar_bg } })
    table.insert(items, { Attribute = { Intensity = 'Normal' } })
    table.insert(items, { Text = '   ' })

    return wezterm.format(items)
end

-- 右端に表示する接続先の一覧を組み立てる。
-- 一覧には、対応する Alt+数字 の数字を添える。文字色は接続先の色であり、
-- タブの色から接続先を読み取るための対応表を兼ねる。
-- leader を押している間は、leader に続くキーの一覧を接続先の一覧の左へ添える。
-- window: Window
-- 戻り値: wezterm.format による書式付きの文字列
local function status_hints(window)
    -- 先行する表示から背景色を引き継がないよう、タブバーの背景色を明示する。
    local items = { { Background = { Color = palette.bar_bg } } }

    if window:leader_is_active() then
        table.insert(items, { Foreground = { AnsiColor = 'Yellow' } })
        table.insert(items, { Attribute = { Intensity = 'Bold' } })
        table.insert(items, { Text = ' ' .. leader_hint })
    end

    table.insert(items, { Attribute = { Intensity = 'Bold' } })
    for i, target in ipairs(spawn_targets) do
        table.insert(items, { Foreground = { Color = palette.dim } })
        table.insert(items, { Text = ' │ ' })
        table.insert(items, { Foreground = { Color = target.color } })
        table.insert(items, { Text = string.format('%d %s', i, target.short) })
    end
    table.insert(items, { Text = ' ' })

    return wezterm.format(items)
end

-- コピーモードの状態に応じて背景色を切り替え、右端の表示を組み立てて置く。左端には何も置かない。
-- update-status による定期的な更新のほか、通知の表示と消去が、その時点で呼ぶ。
-- window: Window
-- pane: アクティブなペインの Pane
local function update_status(window, pane)
    clear_pane_notifications(window, pane)
    local in_copy_mode = window:active_key_table() == 'copy_mode'
    local overrides = window:get_config_overrides() or {}
    local scheme = in_copy_mode and copy_mode_scheme or nil
    if overrides.color_scheme ~= scheme then
        overrides.color_scheme = scheme
        window:set_config_overrides(overrides)
    end

    window:set_left_status('')
    window:set_right_status(
        notice_status() .. copy_mode_status(in_copy_mode) .. branch_status(pane)
            .. pane_list(window) .. status_hints(window)
    )
end

wezterm.on('update-status', update_status)

-- BEL の通知をペインごとに記録し、表示を更新する。
-- window: Window
-- pane: BEL の通知元の Pane
wezterm.on('bell', function(window, pane)
    local pane_window = pane:window()
    if pane_window == nil or pane_window:window_id() ~= window:window_id() then
        return
    end
    local pane_id = pane:pane_id()
    local active_pane = window:active_pane()
    local notification = {
        temporary = window:is_focused() and active_pane:pane_id() == pane_id,
    }
    pane_notifications[pane_id] = notification
    -- 同じ status の再設定ではタブ名を更新しないため、文字を持たない書式を左端へ設定する。続く更新で空文字列へ戻す。
    -- https://github.com/wezterm/wezterm/blob/20240203-110809-5046fc22/wezterm-gui/src/termwindow/mod.rs
    -- 「if status != self.left_status」「self.update_title_post_status();」
    window:set_left_status(wezterm.format { { Attribute = { Intensity = 'Normal' } } })
    update_status(window, active_pane)

    if notification.temporary then
        wezterm.time.call_after(pane_notification_seconds, function()
            -- 古いタイマーでは、後から届いた通知を消さない。
            if pane_notifications[pane_id] ~= notification then
                return
            end
            pane_notifications[pane_id] = nil
            if wezterm.mux.get_pane(pane_id) ~= nil then
                update_status(window, window:active_pane())
            end
        end)
    end
end)

-- 通知を表示する。表示は notice_seconds の後に消える。
-- update-status は 1 秒ごとであり、その次の更新を待つと操作との間が空くため、
-- 表示と消去のいずれも、その時点で右端を組み立て直す。
-- window: Window
-- text: 表示する文字列
local function notify(window, text)
    notice = text
    notice_generation = notice_generation + 1
    local generation = notice_generation
    update_status(window, window:active_pane())

    wezterm.time.call_after(notice_seconds, function()
        -- 消す対象は自身が表示した通知に限る。表示している間に次の通知を表示した場合、
        -- 消す役はそちらの予定が担う。
        if notice_generation ~= generation then
            return
        end
        notice = nil
        update_status(window, window:active_pane())
    end)
end

wezterm.on('copy-finished', function(window)
    notify(window, 'copied!')
end)


-- ---
-- Pane appearance
-- ---
-- 非アクティブなペインの文字と背景を暗くし、アクティブなペインを最も明るくする。
-- tmux の window-style と window-active-style による色分けに対応する。
-- brightness と saturation は倍率であり、1.0 未満の値は元の色より弱い色を与える。
config.inactive_pane_hsb = {
    saturation = 0.7,
    brightness = 0.4,
}

-- ペインの区切り線の色。区切り線は、分割したペインの間へ WezTerm が置く 1 桁または 1 行の境界である。
config.colors.split = palette.split


-- ---
-- Session
-- ---
-- ウィンドウ、タブ、ペインの構成を保存し、次の起動で復元する。
-- tmux-resurrect と tmux-continuum による、セッションの保存と復元に対応する。
-- 状態の保存先。末尾の区切りを含むパスを渡す。
-- 保存先のディレクトリは mise dot apply で作成する。
local state_dir = wezterm.home_dir .. '\\.config\\wezterm\\state\\'

-- WezTerm 自体は構成の保存と復元を持たないため、resurrect.wezterm プラグインを用いる。
-- プラグインの取得は wezterm.plugin.require が行う。初回は GitHub から複製し、以降は
-- %APPDATA%\wezterm\plugins の複製を読み込む。
-- プラグインは読み込み時に os.execute('mkdir ...') を 3 回実行する。状態の保存先は作成済みであるため、読み込み中の mkdir のみを省き、一時的なコンソールウィンドウが表示されないようにする。
-- https://github.com/MLFlexer/resurrect.wezterm/blob/main/plugin/resurrect/utils.lua#L61-L69
-- 「os.execute('mkdir /p ...')」
local function require_resurrect()
    local execute = os.execute
    os.execute = function(command)
        if command:match('^mkdir ') then
            return true, 'exit', 0
        end
        return execute(command)
    end

    local ok, result = pcall(wezterm.plugin.require, 'https://github.com/MLFlexer/resurrect.wezterm')
    os.execute = execute
    if not ok then
        error(result)
    end
    return result
end

local resurrect = require_resurrect()

-- change_state_save_dir は外部の mkdir を実行するため、保存先のフィールドを直接差し替える。
resurrect.state_manager.save_state_dir = state_dir

-- ペイン 1 つにつき保存するスクロールバックの行数の上限。
-- 保存の対象は local ドメインのペインに限られる。WSL のペインの内容は保存しない。
resurrect.state_manager.set_max_nlines(1000)

-- 状態を保存する間隔。WezTerm は終了時のイベントを持たないため、復元できるのは最後の保存の時点である。
local save_interval_seconds = 60

-- 定期的な保存の開始。設定を評価するたびに開始する。
-- 繰り返しは wezterm.time.call_after が担い、その予定は設定を評価し直した時点で失われる。
-- WezTerm は起動時に設定を複数回評価し、以降も再読み込みのたびに評価し直すため、
-- 開始済みであることを wezterm.GLOBAL へ記録して 2 回目以降の評価で開始を省くと、
-- 繰り返しを持たない評価だけが残り、保存が一度も行われない。
-- 評価のたびに開始しても繰り返しは重ならない。前の評価の予定が残らないためである。
resurrect.state_manager.periodic_save {
    interval_seconds = save_interval_seconds,
    save_workspaces = true,
}

-- 手動での保存。定期的な保存の間隔を待たずに、押した時点の構成を保存する。
-- 保存する内容と保存先は定期的な保存と同じであり、次の起動はこの保存を復元する。
-- 保存は端末画面へ何も残さないため、完了を通知としてタブバーの右端へ表示する。
-- tmux-resurrect の prefix + Ctrl-s に対応する。
-- 割り当てを Key bindings の節ではなくここへ置くのは、動作の実体である resurrect を
-- この節で読み込むためである。一覧は key_help が持つため、双方を更新すること。
table.insert(config.keys, {
    key = 's',
    mods = 'LEADER',
    action = wezterm.action_callback(function(window)
        resurrect.state_manager.save_state(resurrect.workspace_state.get_workspace_state())
        resurrect.state_manager.write_current_state(wezterm.mux.get_active_workspace(), 'workspace')
        notify(window, 'セッションを保存しました')
    end),
})

-- 復元の対象とする workspace の記録。起動時の復元はこの記録を読む。
wezterm.on('resurrect.state_manager.periodic_save.finished', function()
    resurrect.state_manager.write_current_state(wezterm.mux.get_active_workspace(), 'workspace')
end)

-- 起動時の復元。記録が無い場合は復元を行わず、WezTerm が既定のウィンドウを開く。
wezterm.on('gui-startup', resurrect.state_manager.resurrect_on_gui_startup)

-- 保存と復元の失敗の記録。記録は Ctrl+Shift+L のデバッグオーバーレイが表示する。
wezterm.on('resurrect.error', function(err)
    wezterm.log_error('resurrect: ' .. tostring(err))
end)


return config
