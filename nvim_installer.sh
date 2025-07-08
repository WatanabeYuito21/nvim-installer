#!/bin/bash

# Neovim インストールスクリプト (Debian/CentOS系のみ対応)
# 参考: https://qiita.com/ksh-fthr/items/48dcc42c7a805320b49a

set -e  # エラーが発生したら停止

# 色付き出力用の関数
print_info() {
    echo -e "\033[32m[INFO]\033[0m $1"
}

print_error() {
    echo -e "\033[31m[ERROR]\033[0m $1"
}

print_warning() {
    echo -e "\033[33m[WARNING]\033[0m $1"
}

# 既存のNeovimをチェック
check_existing_neovim() {
    if command -v nvim &> /dev/null; then
        NVIM_VERSION=$(nvim --version | head -n 1)
        print_info "Neovimは既にインストールされています"
        print_info "バージョン: $NVIM_VERSION"

        print_warning "既存のNeovimを上書きしますか? [y/N]"
        read -p "> " overwrite

        if [[ ! "$overwrite" =~ ^[Yy]$ ]]; then
            print_info "インストールを終了します"
            exit 0
        fi

        print_info "既存のNeovimを上書きしてインストールを続行します"
    fi
}
detect_os() {
    if command -v apt &> /dev/null; then
        OS="debian"
        PKG_CMD="apt"
    elif command -v dnf &> /dev/null; then
        OS="fedora"
        PKG_CMD="dnf"
    elif command -v yum &> /dev/null; then
        OS="centos"
        PKG_CMD="yum"
    else
        print_error "サポートされていないOSです。Debian/Ubuntu または CentOS/RHEL/Fedora のみ対応しています。"
        exit 1
    fi
    print_info "検出されたOS: $OS"
}

# ソースビルド用の依存関係をインストール
install_build_dependencies() {
    print_info "ソースビルド用の依存関係をインストールしています..."

    case $OS in
        debian)
            sudo apt update
            sudo apt install -y git build-essential cmake gettext libtool libtool-bin autoconf automake pkg-config unzip curl
            ;;
        centos)
            sudo yum groupinstall -y "Development Tools"
            sudo yum install -y git cmake3 gettext libtool autoconf automake pkgconfig unzip curl
            ;;
        fedora)
            sudo dnf groupinstall -y "Development Tools"
            sudo dnf install -y git cmake gettext libtool autoconf automake pkgconfig unzip curl
            ;;
    esac
}

# AppImage用の依存関係をインストール
install_appimage_dependencies() {
    print_info "AppImage用の依存関係をインストールしています..."

    case $OS in
        debian)
            sudo apt update
            sudo apt install -y wget curl
            ;;
        centos)
            sudo yum install -y wget curl
            ;;
        fedora)
            sudo dnf install -y wget curl
            ;;
    esac
}

# Neovimをソースからビルド
build_neovim() {
    # ソースビルド用の依存関係をインストール
    install_build_dependencies

    print_info "Neovimをソースからビルドしています..."

    # 作業ディレクトリを作成
    WORK_DIR="$HOME/neovim_build"
    mkdir -p "$WORK_DIR"
    cd "$WORK_DIR"

    # 既存のソースコードがある場合は削除
    if [[ -d "neovim" ]]; then
        print_info "既存のNeovimソースコードを削除しています..."
        rm -rf neovim
    fi

    # Neovimのソースコードをクローン
    print_info "Neovimのソースコードをクローンしています..."
    git clone https://github.com/neovim/neovim.git
    cd neovim

    # 最新の安定版をチェックアウト
    print_info "最新の安定版を取得しています..."
    git checkout stable

    # ビルド
    print_info "ビルドを開始しています..."
    make CMAKE_BUILD_TYPE=Release

    # インストール
    print_info "インストールしています..."
    sudo make install

    # 作業ディレクトリをクリーンアップ
    cd "$HOME"
    rm -rf "$WORK_DIR"
}

# AppImageを使用してインストール
install_appimage() {
    # AppImage用の依存関係をインストール
    install_appimage_dependencies

    print_info "AppImageを使用してNeovimをインストールしています..."

    # インストール先ディレクトリを作成
    INSTALL_DIR="$HOME/.local/bin"
    mkdir -p "$INSTALL_DIR"

    # AppImageをダウンロード
    print_info "Neovim AppImageをダウンロードしています..."
    wget -O "$INSTALL_DIR/nvim" https://github.com/neovim/neovim/releases/latest/download/nvim.appimage

    # 実行権限を付与
    chmod +x "$INSTALL_DIR/nvim"

    # PATHに追加されているかチェック
    if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
        print_info "PATHに$INSTALL_DIRを追加してください:"
        echo "export PATH=\"\$PATH:$INSTALL_DIR\"" >> "$HOME/.bashrc"
        echo "export PATH=\"\$PATH:$INSTALL_DIR\"" >> "$HOME/.zshrc" 2>/dev/null || true
        print_info "シェルを再起動するか、以下のコマンドを実行してください:"
        print_info "source ~/.bashrc"
    fi
}

# パッケージマネージャーを使用してインストール
install_package_manager() {
    print_info "パッケージマネージャーを使用してNeovimをインストールしています..."

    case $OS in
        debian)
            sudo apt update
            sudo apt install -y neovim
            ;;
        centos)
            sudo yum install -y epel-release
            sudo yum install -y neovim python3-neovim
            ;;
        fedora)
            sudo dnf install -y neovim python3-neovim
            ;;
    esac
}

# インストール方法を選択
choose_install_method() {
    echo "Neovimのインストール方法を選択してください:"
    echo "1) パッケージマネージャー (推奨)"
    echo "2) AppImage"
    echo "3) ソースからビルド"
    echo "4) 終了"

    read -p "選択してください [1-4]: " choice

    case $choice in
        1)
            install_package_manager
            ;;
        2)
            install_appimage
            ;;
        3)
            build_neovim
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



# インストール確認
verify_installation() {
    print_info "インストールを確認しています..."

    if command -v nvim &> /dev/null; then
        NVIM_VERSION=$(nvim --version | head -n 1)
        print_info "Neovimが正常にインストールされました"
        print_info "バージョン: $NVIM_VERSION"
        print_info "インストール完了！"
        print_info "Neovimを起動するには 'nvim' コマンドを実行してください"
    else
        print_error "Neovimのインストールに失敗しました"
        exit 1
    fi
}

# メイン処理
main() {
    print_info "Neovimインストールスクリプトを開始します"

    # 既存のNeovimをチェック
    check_existing_neovim

    # OS検出
    detect_os

    # インストール方法選択
    choose_install_method

    # インストール確認
    verify_installation
}

# スクリプト実行
main "$@"
