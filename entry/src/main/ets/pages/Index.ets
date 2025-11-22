import router from '@ohos.router';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DEFAULT_MEMOS, ensureMemoStoreInitialized, generateNextMemoId, Memo, createTextBlock, memoPreviewFromBlocks } from '../common/MemoModel';

ensureMemoStoreInitialized();

interface ThemePalette {
  background: string;
  surface: string;
  card: string;
  border: string;
  textPrimary: string;
  textMuted: string;
  accent: string;
  danger: string;
}

const LIGHT_THEME: ThemePalette = {
  background: '#F5F5F7',
  surface: '#FFFFFF',
  card: '#FFFFFF',
  border: '#E1E3EB',
  textPrimary: '#11121A',
  textMuted: '#6B6F7C',
  accent: '#4F6BFF',
  danger: '#FF6B6B'
};

const DARK_THEME: ThemePalette = {
  background: '#0F1117',
  surface: '#1C1F2A',
  card: '#232836',
  border: '#2E3448',
  textPrimary: '#F4F5FC',
  textMuted: '#9CA3B5',
  accent: '#4F6BFF',
  danger: '#FF7B7B'
};

@Entry
@Component
struct Index {
  @StorageLink('memoList') memos: Memo[] = DEFAULT_MEMOS;
  @State private showNewMemoForm: boolean = false;
  @State private draftTitle: string = '';
  @State private draftTag: string = '';
  @State private draftBodyPreview: string = '';
  @State private formError: string = '';
  @StorageLink('systemColorMode') colorMode: string = 'light';

  private resolvePalette(): ThemePalette {
    const mode = typeof this.colorMode === 'string' ? this.colorMode.toLowerCase() : 'light';
    return mode === 'dark' ? DARK_THEME : LIGHT_THEME;
  }

  build() {
    Stack() {
      Column() {
      Column({ space: 4 }) {
        Text('InstantNote')
          .fontSize(28)
          .fontWeight(FontWeight.Bolder)
          .fontColor(this.resolvePalette().textPrimary);
        Text('Scroll through your memos or start a fresh one.')
          .fontSize(14)
          .fontColor(this.resolvePalette().textMuted);
      }
      .width('100%')
      .padding({ top: 24, bottom: 12 });

      Scroll() {
        Column({ space: 12 }) {
          ForEach(this.memos, (memo: Memo) => {
            Column({ space: 8 }) {
              Text(memo.title)
                .fontSize(20)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.resolvePalette().textPrimary)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
              Text(this.getPreviewContent(memo))
                .fontSize(14)
                .fontColor(this.resolvePalette().textMuted)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
              Row({ space: 8 }) {
                if (memo.tag) {
                  Text(memo.tag)
                    .fontSize(12)
                    .fontColor(this.resolvePalette().textPrimary)
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .backgroundColor(this.resolvePalette().accent)
                    .borderRadius(10);
                }
                Text(this.formatTimestamp(memo.updatedAt))
                  .fontSize(12)
                  .fontColor(this.resolvePalette().textMuted);
              }
            }
            .padding(16)
            .width('100%')
            .backgroundColor(this.resolvePalette().card)
            .borderRadius(16)
            .shadow({ radius: 8, color: '#11000000', offsetY: 2 })
            .gesture(
              LongPressGesture()
                .onAction(() => {
                  this.removeMemo(memo.id);
                })
            )
            .onClick(() => {
              this.openMemo(memo.id);
            });
          }, (memo: Memo) => memo.id.toString());

          if (this.memos.length === 0) {
            Text('No memos yet. Tap "New Note" to get started.')
              .fontSize(16)
              .fontColor(this.resolvePalette().textMuted)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ top: 32 });
          }
        }
        .width('100%');
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1);

        Button('New Note')
          .width('100%')
          .height(48)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .backgroundColor(this.resolvePalette().accent)
          .fontColor(this.resolvePalette().textPrimary)
          .borderRadius(24)
          .onClick(() => this.startNewMemo());
      }
      .width('100%')
      .height('100%')
      .padding({ left: 24, right: 24, bottom: 24 })
      .backgroundColor(this.resolvePalette().background);

      if (this.showNewMemoForm) {
        Stack({ alignContent: Alignment.Center }) {
          Row()
            .width('100%')
            .height('100%')
            .backgroundColor('#B3000000')
            .onClick(() => {
              this.cancelNewMemo();
            });

          Column({ space: 16 }) {
            Text('Create New Memo')
              .fontSize(22)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.resolvePalette().textPrimary);

            TextInput({ placeholder: 'Title', text: this.draftTitle })
              .height(42)
              .backgroundColor(this.resolvePalette().surface)
              .borderRadius(12)
              .padding({ left: 12 })
              .fontColor(this.resolvePalette().textPrimary)
              .onChange((value: string) => {
                this.draftTitle = value;
                this.formError = '';
              });

            TextInput({ placeholder: 'Tag (optional)', text: this.draftTag })
              .height(42)
              .backgroundColor(this.resolvePalette().surface)
              .borderRadius(12)
              .padding({ left: 12 })
              .fontColor(this.resolvePalette().textPrimary)
              .onChange((value: string) => {
                this.draftTag = value;
              });

            TextArea({ placeholder: 'Short description or preview', text: this.draftBodyPreview })
              .height(96)
              .backgroundColor(this.resolvePalette().surface)
              .fontColor(this.resolvePalette().textPrimary)
              .borderRadius(12)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .maxLines(4)
              .onChange((value: string) => {
                this.draftBodyPreview = value;
              });

            if (this.formError.length > 0) {
              Text(this.formError)
                .fontSize(14)
                .fontColor(this.resolvePalette().danger);
            }

            Row({ space: 12 }) {
              Button('Cancel')
                .layoutWeight(1)
                .height(44)
                .backgroundColor(Color.Transparent)
                .border({ color: this.resolvePalette().border, width: 1 })
                .borderRadius(14)
                .fontColor(this.resolvePalette().textPrimary)
                .onClick(() => {
                  this.cancelNewMemo();
                });

              Button('Add')
                .layoutWeight(1)
                .height(44)
                .backgroundColor(this.resolvePalette().accent)
                .borderRadius(14)
                .fontColor(this.resolvePalette().textPrimary)
                .onClick(() => {
                  this.confirmNewMemo();
                });
            }
          }
          .padding(24)
          .width('84%')
          .backgroundColor(this.resolvePalette().surface)
          .borderRadius(24);
        }
        .width('100%')
        .height('100%');
      }
    }
    .width('100%')
    .height('100%');
  }

  private removeMemo(id: number) {
    this.memos = this.memos.filter((memo: Memo) => memo.id !== id);
  }

  private formatTimestamp(timestamp: number): string {
    const date = new Date(timestamp);
    const pad = (value: number) => value.toString().padStart(2, '0');
    return `${pad(date.getMonth() + 1)}/${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}`;
  }

  private startNewMemo() {
    this.showNewMemoForm = true;
    this.formError = '';
  }

  private cancelNewMemo() {
    this.resetNewMemoDraft();
    this.showNewMemoForm = false;
  }

  private confirmNewMemo() {
    const title = this.draftTitle.trim();
    if (title.length === 0) {
      this.formError = 'Title is required.';
      return;
    }
    const previewText = this.draftBodyPreview.trim().length > 0 ? this.draftBodyPreview.trim() : 'New memo created.';
    const tag = this.draftTag.trim();
    const newId = generateNextMemoId(this.memos);
    const textBlock = createTextBlock(1, previewText);
    const newMemo: Memo = {
      id: newId,
      title: title,
      bodyPreview: previewText,
      updatedAt: Date.now(),
      tag: tag.length > 0 ? tag : undefined,
      blocks: [textBlock]
    };
    const updatedList: Memo[] = [newMemo].concat(this.memos);
    this.memos = updatedList;
    this.resetNewMemoDraft();
    this.showNewMemoForm = false;
  }

  private resetNewMemoDraft() {
    this.draftTitle = '';
    this.draftTag = '';
    this.draftBodyPreview = '';
    this.formError = '';
  }

  private async openMemo(memoId: number) {
    try {
      await router.pushUrl({
        url: 'pages/EditMemo',
        params: {
          memoId: memoId
        }
      });
    } catch (error) {
      hilog.error(0x0, 'InstantNote', 'Failed to navigate to EditMemo. Cause: %{public}s', JSON.stringify(error));
    }
  }

  private getPreviewContent(memo: Memo): string {
    if (memo.bodyPreview && memo.bodyPreview.length > 0) {
      return memo.bodyPreview;
    }
    if (memo.blocks && memo.blocks.length > 0) {
      const preview = memoPreviewFromBlocks(memo.blocks);
      if (preview.length > 0) {
        return preview;
      }
    }
    return 'Draft memo content.';
  }
}
