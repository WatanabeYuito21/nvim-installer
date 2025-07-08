# Neovim Installer

Debian/CentOS系Linux用のNeovimインストールスクリプト

## 概要

このスクリプトは、Debian系（Ubuntu、Debian）およびCentOS/RHEL/Fedora系のLinuxディストリビューションにNeovimをインストールするためのシェルスクリプトです。

## サポートOS

- **Debian系**: Ubuntu、Debian (apt)
- **CentOS系**: CentOS、RHEL (yum)
- **Fedora系**: Fedora、RHEL 8+ (dnf)

## インストール方法

### クイックインストール

```bash
# リポジトリをクローン
git clone https://github.com/WatanabeYuito21/nvim-installer.git
cd nvim-installer

# 実行権限を付与
chmod +x nvim_installer.sh

# インストール実行
./nvim_installer.sh
```

### ワンライナーインストール

```bash
curl -fsSL https://raw.githubusercontent.com/WatanabeYuito21/nvim-installer/main/nvim_installer.sh | bash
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

## 機能

- **OS自動判定**: サポートされているLinuxディストリビューションを自動検出
- **既存インストールチェック**: 既にNeovimがインストールされている場合は確認
- **最小限の依存関係**: インストール方法に応じて必要最小限のパッケージのみインストール
- **エラーハンドリング**: 各段階でエラーチェックを実行
- **色付き出力**: 情報、警告、エラーを分かりやすく表示

## 使用例

```bash
$ ./nvim_installer.sh
[INFO] Neovimインストールスクリプトを開始します
[INFO] 検出されたOS: debian
Neovimのインストール方法を選択してください:
1) パッケージマネージャー (推奨)
2) AppImage
3) ソースからビルド
4) 終了
選択してください [1-4]: 1
[INFO] パッケージマネージャーを使用してNeovimをインストールしています...
[INFO] Neovimが正常にインストールされました
[INFO] バージョン: NVIM v0.9.5
[INFO] インストール完了！
[INFO] Neovimを起動するには 'nvim' コマンドを実行してください
```

## トラブルシューティング

### 権限エラー
```bash
chmod +x nvim_installer.sh
```

### Windows改行コードエラー
```bash
dos2unix nvim_installer.sh
```

### サポートされていないOS
現在、macOSやArch Linuxなどは対象外です。

## 参考

- [Neovim公式サイト](https://neovim.io/)
- [参考記事](https://qiita.com/ksh-fthr/items/48dcc42c7a805320b49a)
