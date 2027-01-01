# fukuoka-quarto-ext

教材で共通利用する Quarto の Lua フィルター、PDF 設定、フォント、補助スクリプトを配布します。

## 必要環境

- Quarto 1.11.0 以降
- PDF を生成する場合は XeLaTeX
- 画像注釈スクリプトを使う場合は Python 3.10 以降、uv、Pillow

## 導入

教材プロジェクトのルートで、使用するバージョンのタグを指定して追加します。

```powershell
quarto add work-motonaga/fukuoka-quarto-ext@v0.1.4
```

導入後の `_extensions` は教材リポジトリへコミットしてください。日常のレンダリング時にネットワーク接続は必要ありません。

## 設定

プロジェクトの `_quarto.yml` に拡張を追加します。

```yaml
filters:
  - work-motonaga/fukuoka-quarto-ext
  - quarto
```

指導員向けコールアウトを表示する場合は、プロファイルで次の設定を指定します。

```yaml
show-instructor-callouts: true
```

PDF設定に含まれるフォントとTeXプリアンブルは、拡張ディレクトリ内で相対解決されます。

## 補助スクリプト

インストール後に画像注釈ツールを使う場合は、次の場所を指定します。

```powershell
uv run _extensions/work-motonaga/fukuoka-quarto-ext/scripts/annotate.py prepare textbook/images/example.png
```

受講者版と指導員版のPDFをまとめて出力するスクリプトも同梱されています。

```powershell
pwsh -NoProfile -File _extensions/work-motonaga/fukuoka-quarto-ext/scripts/render-pdf-only.ps1
```

各スクリプトの詳細は同梱のMarkdownまたはスクリプト内のヘルプを参照してください。

## 更新

最新版を追跡せず、次のように明示したタグへ切り替えます。

```powershell
quarto remove work-motonaga/fukuoka-quarto-ext
quarto add work-motonaga/fukuoka-quarto-ext@v0.1.4
quarto list extensions
quarto render
```

`_extension.yml` の version と GitHub Release のタグが一致することを確認してください。

## フォント

UDEV Gothic を `fonts/UDEVGothic_HS_v2.2.0/` に同梱しています。
フォントは SIL Open Font License 1.1 で提供されており、同ディレクトリの `LICENSE` にライセンスの原文を収録しています。

拡張のコードとドキュメントにはリポジトリ直下の MIT License を適用します。
UDEV Gothic はフォント配下の SIL Open Font License 1.1 の対象であり、MIT License には置き換えられません。
