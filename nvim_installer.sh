#!/usr/bin/env bash

# Neovim インストールスクリプト
# 多数のLinuxディストリビューションとmacOSに対応
# 参考: https://qiita.com/ksh-fthr/items/48dcc42c7a805320b49a

set -euo pipefail  # エラー時停止、未定義変数の使用を禁止、パイプエラーを検知

# ================================================================================
# グローバル変数
# ================================================================================

readonly SCRIPT_VERSION="2.0.0"
readonly SCRIPT_NAME=$(basename "$0")
readonly LOG_FILE="${LOG_FILE:-/tmp/nvim_installer_$(date +%Y%m%d_%H%M%S).log}"
readonly WORK_DIR="${WORK_DIR:-$HOME/neovim_build}"
readonly INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"

# デフォルト設定
AUTO_YES=false
INSTALL_METHOD=""
NVIM_VERSION_TAG="stable"
VERBOSE=false
DRY_RUN=false

# ================================================================================
# ユーティリティ関数
# ================================================================================

# ログ出力用の関数
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

# 色付き出力用の関数
print_info() {
    echo -e "\033[32m[INFO]\033[0m $1" | tee -a "$LOG_FILE"
}

print_error() {
    echo -e "\033[31m[ERROR]\033[0m $1" | tee -a "$LOG_FILE" >&2
}

print_warning() {
    echo -e "\033[33m[WARNING]\033[0m $1" | tee -a "$LOG_FILE"
}

print_success() {
    echo -e "\033[1;32m[SUCCESS]\033[0m $1" | tee -a "$LOG_FILE"
}

# デバッグ出力
debug() {
    if [[ "$VERBOSE" == true ]]; then
        echo -e "\033[36m[DEBUG]\033[0m $1" | tee -a "$LOG_FILE"
    fi
}

# ヘルプメッセージを表示
show_help() {
    cat << EOF
使い方: $SCRIPT_NAME [オプション]

Neovim インストールスクリプト - 複数のLinuxディストリビューションとmacOSに対応

オプション:
    -h, --help              このヘルプメッセージを表示
    -v, --version           スクリプトのバージョンを表示
    -m, --method METHOD     インストール方法を指定 (package|appimage|source)
    -y, --yes               すべてのプロンプトに自動でyesと答える
    -t, --tag TAG           インストールするNeovimのバージョンタグ (デフォルト: stable)
    --verbose               詳細な出力を表示
    --dry-run              実際にはインストールせず、実行される操作を表示
    --install-dir DIR       AppImageのインストール先 (デフォルト: ~/.local/bin)
    --work-dir DIR          ソースビルドの作業ディレクトリ (デフォルト: ~/neovim_build)

インストール方法:
    package     - パッケージマネージャーを使用（推奨）
    appimage    - AppImageを使用（最新版）
    source      - ソースからビルド（カスタマイズ可能）

例:
    $SCRIPT_NAME                          # 対話モードで実行
    $SCRIPT_NAME -m package -y            # パッケージマネージャーで自動インストール
    $SCRIPT_NAME -m source -t v0.9.5      # 特定バージョンをソースからビルド
    $SCRIPT_NAME --dry-run --verbose      # ドライランで詳細表示

EOF
    exit 0
}

# バージョン情報を表示
show_version() {
    echo "$SCRIPT_NAME version $SCRIPT_VERSION"
    exit 0
}

# クリーンアップ関数
cleanup() {
    local exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        print_error "スクリプトがエラーで終了しました (終了コード: $exit_code)"
        print_info "ログファイル: $LOG_FILE"
    fi
    # 必要に応じて一時ファイルを削除
}

# エラーハンドラー
error_handler() {
    local line_num=$1
    print_error "エラーが発生しました (行: $line_num)"
    cleanup
    exit 1
}

# トラップ設定
trap 'error_handler ${LINENO}' ERR
trap cleanup EXIT

# ユーザーに確認を求める
ask_confirmation() {
    local message=$1
    if [[ "$AUTO_YES" == true ]]; then
        debug "自動承認モード: $message"
        return 0
    fi

    read -p "$message [y/N]: " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
    else
        return 1
    fi
}

# コマンドの存在チェック
command_exists() {
    command -v "$1" &> /dev/null
}

# 既存のNeovimをチェック
check_existing_neovim() {
    if command_exists nvim; then
        local nvim_version
        nvim_version=$(nvim --version | head -n 1)
        print_info "Neovimは既にインストールされています"
        print_info "バージョン: $nvim_version"
        print_info "インストール場所: $(command -v nvim)"

        if ask_confirmation "既存のNeovimを上書きしますか?"; then
            print_info "既存のNeovimを上書きしてインストールを続行します"
        else
            print_info "インストールを終了します"
            exit 0
        fi
    fi
}

# OS検出（拡張版）
detect_os() {
    debug "OS検出を開始..."

    # macOS検出
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        if command_exists brew; then
            PKG_CMD="brew"
            debug "Homebrewが検出されました"
        else
            print_warning "Homebrewがインストールされていません"
            print_info "Homebrewをインストールするには: https://brew.sh/"
            PKG_CMD=""
        fi
    # Arch Linux系
    elif command_exists pacman; then
        OS="arch"
        PKG_CMD="pacman"
    # Alpine Linux
    elif command_exists apk; then
        OS="alpine"
        PKG_CMD="apk"
    # Debian/Ubuntu系
    elif command_exists apt; then
        OS="debian"
        PKG_CMD="apt"
    # Fedora系
    elif command_exists dnf; then
        OS="fedora"
        PKG_CMD="dnf"
    # CentOS/RHEL系
    elif command_exists yum; then
        OS="centos"
        PKG_CMD="yum"
    # openSUSE系
    elif command_exists zypper; then
        OS="opensuse"
        PKG_CMD="zypper"
    else
        print_error "サポートされていないOSです"
        print_info "サポートOS: Debian/Ubuntu, CentOS/RHEL/Fedora, Arch Linux, Alpine Linux, openSUSE, macOS"
        exit 1
    fi

    print_info "検出されたOS: $OS"
    debug "パッケージマネージャー: $PKG_CMD"
}

# sudo実行（ドライラン対応）
run_sudo() {
    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] sudo $*"
    else
        debug "実行: sudo $*"
        sudo "$@"
    fi
}

# パッケージマネージャーでパッケージをインストール
install_packages() {
    local packages=("$@")

    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] パッケージをインストール: ${packages[*]}"
        return 0
    fi

    case $OS in
        debian)
            run_sudo apt update
            run_sudo apt install -y "${packages[@]}"
            ;;
        centos)
            run_sudo yum install -y "${packages[@]}"
            ;;
        fedora)
            run_sudo dnf install -y "${packages[@]}"
            ;;
        arch)
            run_sudo pacman -S --noconfirm "${packages[@]}"
            ;;
        alpine)
            run_sudo apk add --no-cache "${packages[@]}"
            ;;
        opensuse)
            run_sudo zypper install -y "${packages[@]}"
            ;;
        macos)
            if [[ -n "$PKG_CMD" ]]; then
                brew install "${packages[@]}"
            else
                print_error "Homebrewが必要です"
                exit 1
            fi
            ;;
    esac
}

# ソースビルド用の依存関係をインストール
install_build_dependencies() {
    print_info "ソースビルド用の依存関係をインストールしています..."

    case $OS in
        debian)
            install_packages git build-essential cmake gettext libtool libtool-bin autoconf automake pkg-config unzip curl
            ;;
        centos)
            run_sudo yum groupinstall -y "Development Tools"
            install_packages git cmake3 gettext libtool autoconf automake pkgconfig unzip curl
            ;;
        fedora)
            run_sudo dnf groupinstall -y "Development Tools"
            install_packages git cmake gettext libtool autoconf automake pkgconfig unzip curl
            ;;
        arch)
            install_packages base-devel git cmake unzip curl
            ;;
        alpine)
            install_packages build-base git cmake automake autoconf libtool pkgconf curl unzip gettext-dev
            ;;
        opensuse)
            run_sudo zypper install -y -t pattern devel_basis
            install_packages git cmake gettext-tools libtool autoconf automake pkg-config unzip curl
            ;;
        macos)
            install_packages cmake automake pkg-config gettext curl
            ;;
    esac
}

# AppImage用の依存関係をインストール
install_appimage_dependencies() {
    print_info "AppImage用の依存関係をインストールしています..."

    case $OS in
        debian|centos|fedora|arch|alpine|opensuse)
            install_packages wget curl fuse
            ;;
        macos)
            print_warning "macOSではAppImageはサポートされていません"
            print_info "代わりにHomebrewまたはソースビルドを使用してください"
            exit 1
            ;;
    esac
}

# Neovimをソースからビルド
build_neovim() {
    # ソースビルド用の依存関係をインストール
    install_build_dependencies

    print_info "Neovimをソースからビルドしています..."
    print_info "バージョン: $NVIM_VERSION_TAG"

    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] ソースからビルドします"
        return 0
    fi

    # 作業ディレクトリを作成
    mkdir -p "$WORK_DIR"
    cd "$WORK_DIR" || exit 1

    # 既存のソースコードがある場合は削除
    if [[ -d "neovim" ]]; then
        print_info "既存のNeovimソースコードを削除しています..."
        rm -rf neovim
    fi

    # Neovimのソースコードをクローン
    print_info "Neovimのソースコードをクローンしています..."
    git clone https://github.com/neovim/neovim.git
    cd neovim || exit 1

    # 指定されたバージョンをチェックアウト
    print_info "バージョン $NVIM_VERSION_TAG をチェックアウトしています..."
    git checkout "$NVIM_VERSION_TAG"

    # ビルド
    print_info "ビルドを開始しています（これには数分かかる場合があります）..."

    # CentOSの場合cmake3を使用
    local cmake_cmd="cmake"
    if [[ "$OS" == "centos" ]] && command_exists cmake3; then
        cmake_cmd="cmake3"
    fi

    make CMAKE_BUILD_TYPE=Release CMAKE_EXTRA_FLAGS="-DCMAKE_INSTALL_PREFIX=/usr/local"

    # インストール
    print_info "インストールしています..."
    run_sudo make install

    # 作業ディレクトリをクリーンアップ
    if ask_confirmation "作業ディレクトリ ($WORK_DIR) を削除しますか?"; then
        cd "$HOME" || exit 1
        rm -rf "$WORK_DIR"
        print_info "作業ディレクトリを削除しました"
    else
        print_info "作業ディレクトリを保持します: $WORK_DIR"
    fi
}

# アーキテクチャを検出
detect_architecture() {
    local arch
    arch=$(uname -m)

    case $arch in
        x86_64|amd64)
            echo "x86_64"
            ;;
        aarch64|arm64)
            echo "arm64"
            ;;
        *)
            print_error "サポートされていないアーキテクチャです: $arch"
            exit 1
            ;;
    esac
}

# AppImageを使用してインストール
install_appimage() {
    # AppImage用の依存関係をインストール
    install_appimage_dependencies

    print_info "AppImageを使用してNeovimをインストールしています..."

    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] AppImageをダウンロードしてインストールします"
        return 0
    fi

    # インストール先ディレクトリを作成
    mkdir -p "$INSTALL_DIR"

    # 既存のAppImageをバックアップ
    if [[ -f "$INSTALL_DIR/nvim" ]]; then
        local backup_file="$INSTALL_DIR/nvim.backup.$(date +%Y%m%d_%H%M%S)"
        print_info "既存のAppImageをバックアップしています: $backup_file"
        mv "$INSTALL_DIR/nvim" "$backup_file"
    fi

    # AppImageをダウンロード
    print_info "Neovim AppImageをダウンロードしています..."

    # アーキテクチャを検出
    local arch
    arch=$(detect_architecture)
    debug "検出されたアーキテクチャ: $arch"

    # バージョンタグとアーキテクチャに基づいてURLを決定
    local download_url
    local appimage_name="nvim-linux-${arch}.appimage"

    if [[ "$NVIM_VERSION_TAG" == "stable" || "$NVIM_VERSION_TAG" == "latest" ]]; then
        download_url="https://github.com/neovim/neovim/releases/latest/download/${appimage_name}"
    else
        download_url="https://github.com/neovim/neovim/releases/download/${NVIM_VERSION_TAG}/${appimage_name}"
    fi

    debug "ダウンロードURL: $download_url"

    if ! wget -O "$INSTALL_DIR/nvim" "$download_url"; then
        print_error "AppImageのダウンロードに失敗しました"
        exit 1
    fi

    # 実行権限を付与
    chmod +x "$INSTALL_DIR/nvim"

    # PATHに追加されているかチェック
    if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
        print_warning "PATHに$INSTALL_DIRが含まれていません"

        if ask_confirmation "PATHに$INSTALL_DIRを追加しますか?"; then
            # シェル設定ファイルに追加
            local shell_config=""
            if [[ -f "$HOME/.bashrc" ]]; then
                shell_config="$HOME/.bashrc"
            elif [[ -f "$HOME/.zshrc" ]]; then
                shell_config="$HOME/.zshrc"
            fi

            if [[ -n "$shell_config" ]]; then
                echo "export PATH=\"\$PATH:$INSTALL_DIR\"" >> "$shell_config"
                print_info "$shell_config に追加しました"
                print_info "シェルを再起動するか、以下のコマンドを実行してください:"
                print_info "  source $shell_config"
            fi
        else
            print_info "手動でPATHに追加してください:"
            print_info "  export PATH=\"\$PATH:$INSTALL_DIR\""
        fi
    fi
}

# パッケージマネージャーを使用してインストール
install_package_manager() {
    print_info "パッケージマネージャーを使用してNeovimをインストールしています..."

    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] パッケージマネージャーでインストールします"
        return 0
    fi

    case $OS in
        debian)
            run_sudo apt update
            install_packages neovim
            ;;
        centos)
            # EPELリポジトリを有効化
            run_sudo yum install -y epel-release
            install_packages neovim python3-neovim
            ;;
        fedora)
            install_packages neovim python3-neovim
            ;;
        arch)
            install_packages neovim
            ;;
        alpine)
            install_packages neovim
            ;;
        opensuse)
            install_packages neovim
            ;;
        macos)
            install_packages neovim
            ;;
    esac
}

# インストール方法を選択
choose_install_method() {
    # コマンドラインで指定された場合はそれを使用
    if [[ -n "$INSTALL_METHOD" ]]; then
        debug "コマンドラインで指定されたインストール方法: $INSTALL_METHOD"
        return
    fi

    echo ""
    echo "Neovimのインストール方法を選択してください:"
    echo "  1) パッケージマネージャー (推奨・簡単)"
    echo "  2) AppImage (最新版)"
    echo "  3) ソースからビルド (カスタマイズ可能)"
    echo "  4) 終了"
    echo ""

    read -p "選択してください [1-4]: " -r choice

    case $choice in
        1)
            INSTALL_METHOD="package"
            ;;
        2)
            INSTALL_METHOD="appimage"
            ;;
        3)
            INSTALL_METHOD="source"
            ;;
        4)
            print_info "インストールを終了します"
            exit 0
            ;;
        *)
            print_error "無効な選択です"
            choose_install_method
            ;;
    esac
}

# インストール方法を実行
execute_install_method() {
    case $INSTALL_METHOD in
        package)
            install_package_manager
            ;;
        appimage)
            install_appimage
            ;;
        source)
            build_neovim
            ;;
        *)
            print_error "無効なインストール方法: $INSTALL_METHOD"
            print_info "有効な方法: package, appimage, source"
            exit 1
            ;;
    esac
}

# インストール確認
verify_installation() {
    print_info "インストールを確認しています..."

    if [[ "$DRY_RUN" == true ]]; then
        print_info "[DRY RUN] インストールの確認をスキップします"
        return 0
    fi

    if command_exists nvim; then
        local nvim_version
        nvim_version=$(nvim --version | head -n 1)
        local nvim_path
        nvim_path=$(command -v nvim)

        print_success "Neovimが正常にインストールされました！"
        print_info "バージョン: $nvim_version"
        print_info "パス: $nvim_path"
        print_info ""
        print_info "Neovimを起動するには 'nvim' コマンドを実行してください"
        print_info "ヘルプを表示するには 'nvim --help' を実行してください"
    else
        print_error "Neovimのインストールに失敗しました"
        print_info "ログファイルを確認してください: $LOG_FILE"
        exit 1
    fi
}

# コマンドライン引数をパース
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                ;;
            -v|--version)
                show_version
                ;;
            -m|--method)
                INSTALL_METHOD="$2"
                shift 2
                ;;
            -y|--yes)
                AUTO_YES=true
                shift
                ;;
            -t|--tag)
                NVIM_VERSION_TAG="$2"
                shift 2
                ;;
            --verbose)
                VERBOSE=true
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                print_warning "ドライランモード: 実際にはインストールしません"
                shift
                ;;
            --install-dir)
                INSTALL_DIR="$2"
                shift 2
                ;;
            --work-dir)
                WORK_DIR="$2"
                shift 2
                ;;
            *)
                print_error "不明なオプション: $1"
                echo "ヘルプを表示するには --help を使用してください"
                exit 1
                ;;
        esac
    done
}

# メイン処理
main() {
    # コマンドライン引数をパース
    parse_arguments "$@"

    print_info "==================================================="
    print_info "  Neovim インストールスクリプト v$SCRIPT_VERSION"
    print_info "==================================================="
    print_info "ログファイル: $LOG_FILE"

    # 既存のNeovimをチェック
    check_existing_neovim

    # OS検出
    detect_os

    # インストール方法選択
    choose_install_method

    # インストール方法を実行
    print_info ""
    print_info "インストール方法: $INSTALL_METHOD"
    print_info "バージョンタグ: $NVIM_VERSION_TAG"
    print_info ""

    if ! ask_confirmation "インストールを続行しますか?"; then
        print_info "インストールをキャンセルしました"
        exit 0
    fi

    execute_install_method

    # インストール確認
    print_info ""
    verify_installation

    print_info ""
    print_success "すべての処理が完了しました！"
}

# スクリプト実行
main "$@"
