# Neovim Installer

汎用的で使いやすいNeovimインストールスクリプト

## 概要

このスクリプトは、複数のLinuxディストリビューションとmacOSにNeovimをインストールするための汎用的なシェルスクリプトです。対話モードとコマンドラインオプションの両方をサポートし、自動化にも対応しています。

## サポートOS

- **Debian系**: Ubuntu、Debian (apt)
- **CentOS系**: CentOS、RHEL (yum)
- **Fedora系**: Fedora、RHEL 8+ (dnf)
- **Arch Linux系**: Arch Linux、Manjaro (pacman)
- **Alpine Linux**: Alpine (apk)
- **openSUSE系**: openSUSE (zypper)
- **macOS**: macOS (Homebrew)

## インストール方法

### クイックインストール（対話モード）

```bash
# リポジトリをクローン
git clone https://github.com/WatanabeYuito21/nvim-installer.git
cd nvim-installer

# 実行権限を付与
chmod +x nvim_installer.sh

# インストール実行（対話モード）
./nvim_installer.sh
```

### ワンライナーインストール

```bash
curl -fsSL https://raw.githubusercontent.com/WatanabeYuito21/nvim-installer/main/nvim_installer.sh | bash
```

### 自動インストール（非対話モード）

```bash
# パッケージマネージャーで自動インストール
./nvim_installer.sh -m package -y

# AppImageで自動インストール
./nvim_installer.sh -m appimage -y

# ソースから特定バージョンをビルド
./nvim_installer.sh -m source -t v0.9.5 -y
```

## インストールオプション

スクリプトを実行すると、以下の3つのインストール方法から選択できます：

### 1. パッケージマネージャー（推奨）
- 最も簡単で安全な方法
- OSのパッケージマネージャーを使用
- 依存関係は自動で解決

### 2. AppImage
- 最新版を取得可能
- 依存関係の問題が少ない
- `~/.local/bin/nvim` にインストール

### 3. ソースからビルド
- 最新の開発版を取得可能
- カスタマイズ可能
- ビルドに時間がかかる

## コマンドラインオプション

```bash
使い方: nvim_installer.sh [オプション]

オプション:
    -h, --help              ヘルプメッセージを表示
    -v, --version           スクリプトのバージョンを表示
    -m, --method METHOD     インストール方法を指定 (package|appimage|source)
    -y, --yes               すべてのプロンプトに自動でyesと答える
    -t, --tag TAG           インストールするNeovimのバージョンタグ (デフォルト: stable)
    --verbose               詳細な出力を表示
    --dry-run              実際にはインストールせず、実行される操作を表示
    --install-dir DIR       AppImageのインストール先 (デフォルト: ~/.local/bin)
    --work-dir DIR          ソースビルドの作業ディレクトリ (デフォルト: ~/neovim_build)
```

## 機能

### 主要機能

- **多様なOS対応**: Debian、Ubuntu、CentOS、Fedora、Arch Linux、Alpine、openSUSE、macOS
- **複数のインストール方法**: パッケージマネージャー、AppImage、ソースビルド
- **対話モードと非対話モード**: 手動インストールと自動化の両方に対応
- **バージョン指定**: 特定のNeovimバージョンをインストール可能
- **ドライランモード**: 実際にインストールせずに動作を確認

### 追加機能

- **OS自動判定**: サポートされているLinuxディストリビューションを自動検出
- **既存インストールチェック**: 既にNeovimがインストールされている場合は確認
- **最小限の依存関係**: インストール方法に応じて必要最小限のパッケージのみインストール
- **エラーハンドリング**: 各段階でエラーチェックと自動クリーンアップ
- **色付き出力**: 情報、警告、エラーを分かりやすく表示
- **ログ機能**: すべての操作をログファイルに記録
- **バックアップ機能**: 既存のインストールを上書きする前にバックアップ

## 使用例

### 対話モードでのインストール

```bash
$ ./nvim_installer.sh
===================================================
  Neovim インストールスクリプト v2.0.0
===================================================
[INFO] ログファイル: /tmp/nvim_installer_20231105_120000.log
[INFO] 検出されたOS: debian

Neovimのインストール方法を選択してください:
  1) パッケージマネージャー (推奨・簡単)
  2) AppImage (最新版)
  3) ソースからビルド (カスタマイズ可能)
  4) 終了

選択してください [1-4]: 1

[INFO] インストール方法: package
[INFO] バージョンタグ: stable

インストールを続行しますか? [y/N]: y
[INFO] パッケージマネージャーを使用してNeovimをインストールしています...
[SUCCESS] Neovimが正常にインストールされました！
[INFO] バージョン: NVIM v0.9.5
[INFO] パス: /usr/bin/nvim
[SUCCESS] すべての処理が完了しました！
```

### 自動インストールの例

```bash
# パッケージマネージャーで自動インストール
$ ./nvim_installer.sh -m package -y

# AppImageで最新版をインストール
$ ./nvim_installer.sh -m appimage -y

# 特定バージョンをソースからビルド
$ ./nvim_installer.sh -m source -t v0.9.5 -y

# ドライランで実行内容を確認
$ ./nvim_installer.sh --dry-run -m package -y --verbose

# カスタムインストール先でAppImageをインストール
$ ./nvim_installer.sh -m appimage --install-dir ~/bin -y
```

## トラブルシューティング

### 権限エラー
実行権限を付与してください：
```bash
chmod +x nvim_installer.sh
```

### Windows改行コードエラー
Windows環境からファイルをコピーした場合：
```bash
dos2unix nvim_installer.sh
# または
sed -i 's/\r$//' nvim_installer.sh
```

### ログファイルの確認
エラーが発生した場合は、ログファイルを確認してください：
```bash
# ログファイルの場所は実行時に表示されます
cat /tmp/nvim_installer_*.log
```

### ドライランで事前確認
実際にインストールする前に、ドライランモードで動作を確認できます：
```bash
./nvim_installer.sh --dry-run -m package -y --verbose
```

### macOSでHomebrewが必要
macOSでは、Homebrewが必要です。インストールされていない場合：
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

## テスト

テストスクリプトが含まれています：

```bash
# テストを実行
./test_installer.sh
```

テストには以下が含まれます：
- 基本チェック（ファイル存在、実行権限、Shebang）
- コマンドラインオプションのテスト
- 構文チェック
- 関数の存在チェック
- セキュリティチェック
- コード品質チェック（shellcheckが利用可能な場合）

## 変更履歴

### v2.0.0
- より多くのLinuxディストリビューションをサポート（Arch、Alpine、openSUSE）
- macOSサポートを追加
- コマンドラインオプションを追加
- 非対話モード（--yes）を追加
- バージョン指定機能を追加
- ドライランモードを追加
- ログ機能を追加
- エラーハンドリングとクリーンアップを改善
- バックアップ機能を追加
- テストスクリプトを追加

### v1.0.0
- 初期リリース
- Debian/CentOS/Fedoraサポート
- 対話モードのみ

## 参考

- [Neovim公式サイト](https://neovim.io/)
- [Neovim GitHub](https://github.com/neovim/neovim)
- [参考記事](https://qiita.com/ksh-fthr/items/48dcc42c7a805320b49a)

## ライセンス

MIT License

## コントリビューション

バグ報告や機能リクエストは、GitHubのIssuesでお願いします。プルリクエストも歓迎します。
