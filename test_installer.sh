#!/usr/bin/env bash

# Neovim インストールスクリプトのテスト
# このスクリプトは nvim_installer.sh の各機能をテストします

set -euo pipefail

# テスト結果の集計
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=0

# 色付き出力
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# テスト結果を表示
print_test_result() {
    local test_name=$1
    local result=$2

    TESTS_TOTAL=$((TESTS_TOTAL + 1))

    if [[ "$result" == "PASS" ]]; then
        echo -e "${GREEN}✓${NC} PASS: $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗${NC} FAIL: $test_name"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

# テストセクションのヘッダー
print_test_section() {
    echo ""
    echo -e "${YELLOW}==== $1 ====${NC}"
}

# スクリプトのパスを取得
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_SCRIPT="$SCRIPT_DIR/nvim_installer.sh"

# ================================================================================
# テスト開始
# ================================================================================

echo "=========================================="
echo "  Neovim Installer Test Suite"
echo "=========================================="
echo "テスト対象: $INSTALLER_SCRIPT"
echo ""

# ================================================================================
# 基本チェック
# ================================================================================

print_test_section "基本チェック"

# スクリプトが存在するか
if [[ -f "$INSTALLER_SCRIPT" ]]; then
    print_test_result "スクリプトファイルが存在する" "PASS"
else
    print_test_result "スクリプトファイルが存在する" "FAIL"
    exit 1
fi

# スクリプトが実行可能か
if [[ -x "$INSTALLER_SCRIPT" ]]; then
    print_test_result "スクリプトが実行可能" "PASS"
else
    print_test_result "スクリプトが実行可能" "FAIL"
fi

# Shebangが正しいか
if head -n 1 "$INSTALLER_SCRIPT" | grep -q "^#!/usr/bin/env bash"; then
    print_test_result "Shebangが正しい" "PASS"
else
    print_test_result "Shebangが正しい" "FAIL"
fi

# ================================================================================
# コマンドラインオプションのテスト
# ================================================================================

print_test_section "コマンドラインオプションのテスト"

# --help オプション
if "$INSTALLER_SCRIPT" --help > /dev/null 2>&1; then
    print_test_result "--help オプションが動作する" "PASS"
else
    print_test_result "--help オプションが動作する" "FAIL"
fi

# --version オプション
if "$INSTALLER_SCRIPT" --version > /dev/null 2>&1; then
    print_test_result "--version オプションが動作する" "PASS"
else
    print_test_result "--version オプションが動作する" "FAIL"
fi

# --dry-run オプション（エラーなく実行できるか）
if LOG_FILE="/tmp/test_installer_dryrun.log" "$INSTALLER_SCRIPT" --dry-run -m package -y > /dev/null 2>&1; then
    print_test_result "--dry-run オプションが動作する" "PASS"
else
    print_test_result "--dry-run オプションが動作する" "FAIL"
fi

# ================================================================================
# 構文チェック
# ================================================================================

print_test_section "構文チェック"

# bash -n で構文チェック
if bash -n "$INSTALLER_SCRIPT" 2>/dev/null; then
    print_test_result "bash構文チェック" "PASS"
else
    print_test_result "bash構文チェック" "FAIL"
fi

# ================================================================================
# 関数の存在チェック
# ================================================================================

print_test_section "関数の存在チェック"

# 主要な関数が定義されているかチェック
required_functions=(
    "print_info"
    "print_error"
    "print_warning"
    "detect_os"
    "check_existing_neovim"
    "install_build_dependencies"
    "install_appimage_dependencies"
    "build_neovim"
    "install_appimage"
    "install_package_manager"
    "verify_installation"
    "main"
)

for func in "${required_functions[@]}"; do
    if grep -q "^${func}()" "$INSTALLER_SCRIPT" || grep -q "^${func} ()" "$INSTALLER_SCRIPT"; then
        print_test_result "関数 '$func' が定義されている" "PASS"
    else
        print_test_result "関数 '$func' が定義されている" "FAIL"
    fi
done

# ================================================================================
# セキュリティチェック
# ================================================================================

print_test_section "セキュリティチェック"

# set -e または set -euo pipefail が使われているか
if grep -q "set -e" "$INSTALLER_SCRIPT"; then
    print_test_result "エラー時の停止が設定されている (set -e)" "PASS"
else
    print_test_result "エラー時の停止が設定されている (set -e)" "FAIL"
fi

# 危険なコマンド（rm -rf / など）が使われていないか
if grep -q "rm -rf /" "$INSTALLER_SCRIPT"; then
    print_test_result "危険なコマンド (rm -rf /) が使われていない" "FAIL"
else
    print_test_result "危険なコマンド (rm -rf /) が使われていない" "PASS"
fi

# ================================================================================
# コード品質チェック
# ================================================================================

print_test_section "コード品質チェック"

# shellcheck が利用可能か確認
if command -v shellcheck > /dev/null 2>&1; then
    # shellcheckを実行（警告を除外）
    if shellcheck -e SC2034,SC2317 "$INSTALLER_SCRIPT" > /dev/null 2>&1; then
        print_test_result "shellcheck によるコード品質チェック" "PASS"
    else
        echo "  shellcheck の警告/エラー:"
        shellcheck -e SC2034,SC2317 "$INSTALLER_SCRIPT" || true
        print_test_result "shellcheck によるコード品質チェック" "FAIL"
    fi
else
    echo "  shellcheck がインストールされていません（スキップ）"
fi

# ================================================================================
# ドキュメントチェック
# ================================================================================

print_test_section "ドキュメントチェック"

# README.md が存在するか
if [[ -f "$SCRIPT_DIR/README.md" ]]; then
    print_test_result "README.md が存在する" "PASS"
else
    print_test_result "README.md が存在する" "FAIL"
fi

# ================================================================================
# テスト結果のサマリー
# ================================================================================

echo ""
echo "=========================================="
echo "  テスト結果サマリー"
echo "=========================================="
echo "総テスト数: $TESTS_TOTAL"
echo -e "${GREEN}成功: $TESTS_PASSED${NC}"
echo -e "${RED}失敗: $TESTS_FAILED${NC}"
echo ""

if [[ $TESTS_FAILED -eq 0 ]]; then
    echo -e "${GREEN}すべてのテストが成功しました！${NC}"
    exit 0
else
    echo -e "${RED}$TESTS_FAILED 個のテストが失敗しました${NC}"
    exit 1
fi
