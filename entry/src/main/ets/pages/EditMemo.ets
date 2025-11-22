import router from '@ohos.router';
import filePicker from '@ohos.file.picker';
import { hilog } from '@kit.PerformanceAnalysisKit';
import prompt from '@ohos.promptAction';
import {
  DEFAULT_MEMOS,
  Memo,
  MemoBlock,
  ImageMemoBlock,
  MemoImageAsset,
  createTextBlock,
  createImageBlock,
  cloneMemoBlocks,
  ensureMemoStoreInitialized,
  generateNextMemoId,
  getNextBlockId,
  memoPreviewFromBlocks
} from '../common/MemoModel';

ensureMemoStoreInitialized();

interface MemoRouteParams {
  memoId?: number;
}

const PHOTO_ASSET_SEQUENCE: MemoImageAsset[] = ['background', 'foreground', 'startIcon'];

interface EditorTheme {
  background: string;
  card: string;
  input: string;
  textPrimary: string;
  textMuted: string;
  accent: string;
  accentDisabled: string;
  border: string;
  imagePlaceholder: string;
}

const LIGHT_EDITOR_THEME: EditorTheme = {
  background: '#F5F5F7',
  card: '#FFFFFF',
  input: '#FFFFFF',
  textPrimary: '#11121A',
  textMuted: '#6B6F7C',
  accent: '#4F6BFF',
  accentDisabled: '#B0B7D0',
  border: '#E1E3EB',
  imagePlaceholder: '#D7DBEA'
};

const DARK_EDITOR_THEME: EditorTheme = {
  background: '#0F1117',
  card: '#232836',
  input: '#1F2432',
  textPrimary: '#F4F5FC',
  textMuted: '#9CA3B5',
  accent: '#4F6BFF',
  accentDisabled: '#3A4156',
  border: '#2E3448',
  imagePlaceholder: '#3B4158'
};

@Entry
@Component
struct EditMemo {
  @StorageLink('memoList') memoList: Memo[] = DEFAULT_MEMOS;
  @StorageLink('systemColorMode') colorMode: string = 'light';
  @State private title: string = '';
  @State private tag: string = '';
  @State private blocks: MemoBlock[] = [createTextBlock(1, '')];
  @State private lastSavedMessage: string = 'Autosave enabled';
  @State private canUndo: boolean = false;
  @State private canRedo: boolean = false;
  @State private activeBlockId: number = -1;
  private memoId: number = 0;
  private autoSaveTimer: number = -1;
  private undoStack: string[] = [];
  private redoStack: string[] = [];
  private nextBlockId: number = 2;
  private photoAssetIndex: number = 0;

  private resolveEditorPalette(): EditorTheme {
    const mode = typeof this.colorMode === 'string' ? this.colorMode.toLowerCase() : 'light';
    return mode === 'dark' ? DARK_EDITOR_THEME : LIGHT_EDITOR_THEME;
  }

  aboutToAppear(): void {
    this.loadMemoFromParams();
  }

  aboutToDisappear(): void {
    this.flushPendingSave();
  }

  build() {
    Column() {
      this.renderToolbar();

      Scroll() {
        Column({ space: 16 }) {
          TextInput({ placeholder: 'Memo Title', text: this.title })
            .height(48)
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(this.resolveEditorPalette().input)
            .borderRadius(16)
            .padding({ left: 16, right: 16 })
            .fontColor(this.resolveEditorPalette().textPrimary)
            .onChange((value: string) => {
              this.title = value;
              this.queueAutosave();
            });

          TextInput({ placeholder: 'Tag (optional)', text: this.tag })
            .height(42)
            .backgroundColor(this.resolveEditorPalette().input)
            .borderRadius(12)
            .padding({ left: 12, right: 12 })
            .fontColor(this.resolveEditorPalette().textPrimary)
            .onChange((value: string) => {
              this.tag = value;
              this.queueAutosave();
            });

          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Text('Memo Content')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.resolveEditorPalette().textPrimary);
              Text(this.lastSavedMessage)
                .fontSize(12)
                .fontColor(this.resolveEditorPalette().textMuted);
            }

            Column({ space: 16 }) {
              ForEach(this.blocks, (block: MemoBlock) => {
                if (block.type === 'text') {
                  Column() {
                    TextArea({
                      placeholder: 'Capture your thoughts...',
                      text: block.content
                    })
                      .minFontSize(14)
                      .fontSize(16)
                      .height(160)
                      .backgroundColor(this.resolveEditorPalette().input)
                      .borderRadius(14)
                      .fontColor(this.resolveEditorPalette().textPrimary)
                      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
                      .onFocus(() => {
                        this.setFocusedBlock(block.id);
                      })
                      .onChange((value: string) => {
                        this.onTextBlockChange(block.id, value);
                      })
                      .onBlur(() => {
                        if (this.activeBlockId === block.id) {
                          this.activeBlockId = -1;
                        }
                        this.cleanupInactiveEmptyTextBlocks();
                      })
                      .gesture(
                        LongPressGesture()
                          .onAction(() => {
                            this.confirmBlockRemoval(block.id);
                          })
                      )
                      .onChange((value: string) => {
                        this.onTextBlockChange(block.id, value);
                      });
                  }
                  .width('100%')
                  .border({
                    color: this.activeBlockId === block.id ? this.resolveEditorPalette().accent : Color.Transparent,
                    width: this.activeBlockId === block.id ? 2 : 0
                  })
                  .borderRadius(16);
                } else {
                  Column({ space: 10 }) {
                    Image(this.resolveImageSource(block))
                      .width('100%')
                      .height(200)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(16)
                      .backgroundColor(this.resolveEditorPalette().imagePlaceholder)
                      .onClick(() => {
                        this.setFocusedBlock(block.id);
                      });
                    Text('Photo inserted')
                      .fontSize(12)
                      .fontColor(this.resolveEditorPalette().textMuted)
                      .textAlign(TextAlign.Center);
                  }
                  .width('100%')
                  .backgroundColor(this.resolveEditorPalette().card)
                  .borderRadius(16)
                  .padding({ top: 8, bottom: 12 })
                  .gesture(
                    LongPressGesture()
                      .onAction(() => {
                        this.confirmBlockRemoval(block.id);
                      })
                  );
                }
              }, (block: MemoBlock) => block.id.toString());
            }
          }
        }
        .padding({ top: 20, left: 20, right: 20, bottom: 20 });
      }
      .layoutWeight(1);
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.resolveEditorPalette().background);
  }

  @Builder
  private renderToolbar() {
    Row({ space: 12 }) {
      Button('Back')
        .height(40)
        .layoutWeight(1)
        .backgroundColor(Color.Transparent)
        .border({ color: this.resolveEditorPalette().border, width: 1 })
        .borderRadius(12)
        .fontColor(this.resolveEditorPalette().textPrimary)
        .onClick(() => {
          this.navigateBack();
        });

      Button('Undo')
        .height(40)
        .layoutWeight(1)
        .backgroundColor(this.canUndo ? this.resolveEditorPalette().accent : this.resolveEditorPalette().accentDisabled)
        .fontColor(this.resolveEditorPalette().textPrimary)
        .borderRadius(12)
        .onClick(() => this.undo())
        .enabled(this.canUndo);

      Button('Redo')
        .height(40)
        .layoutWeight(1)
        .backgroundColor(this.canRedo ? this.resolveEditorPalette().accent : this.resolveEditorPalette().accentDisabled)
        .fontColor(this.resolveEditorPalette().textPrimary)
        .borderRadius(12)
        .onClick(() => this.redo())
        .enabled(this.canRedo);

      Button('+')
        .height(40)
        .layoutWeight(1)
        .backgroundColor(this.resolveEditorPalette().card)
        .fontColor(this.resolveEditorPalette().textPrimary)
        .border({ color: this.resolveEditorPalette().border, width: 1 })
        .borderRadius(12)
        .onClick(() => {
          this.handleInsertTextBlock();
        });

      Button('Insert')
        .height(40)
        .layoutWeight(1)
        .backgroundColor(this.resolveEditorPalette().accent)
        .fontColor(this.resolveEditorPalette().textPrimary)
        .borderRadius(12)
        .onClick(() => {
          this.handleInsertPhoto();
        });
    }
    .padding({ top: 16, left: 16, right: 16, bottom: 8 })
    .backgroundColor(this.resolveEditorPalette().card)
    .shadow({ radius: 6, color: this.colorMode === 'dark' ? '#66000000' : '#11000000', offsetY: 2 });
  }

  private loadMemoFromParams() {
    const params = router.getParams() as MemoRouteParams;
    if (params && params.memoId !== undefined) {
      const existing = this.memoList.find((memo: Memo) => memo.id === params.memoId);
      if (existing) {
        this.memoId = existing.id;
        this.title = existing.title;
        this.tag = existing.tag ? existing.tag : '';
        const sourceBlocks = existing.blocks && existing.blocks.length > 0 ?
          cloneMemoBlocks(existing.blocks) :
          [createTextBlock(1, existing.bodyPreview)];
        this.blocks = sourceBlocks;
        this.nextBlockId = getNextBlockId(sourceBlocks);
        if (sourceBlocks.length > 0) {
          this.activeBlockId = sourceBlocks[0].id;
        }
        return;
      }
    }
    this.memoId = 0;
    this.title = '';
    this.tag = '';
    this.blocks = [createTextBlock(1, '')];
    this.nextBlockId = 2;
    this.activeBlockId = 1;
  }

  private queueAutosave() {
    this.lastSavedMessage = 'Saving...';
    if (this.autoSaveTimer !== -1) {
      clearTimeout(this.autoSaveTimer);
    }
    this.autoSaveTimer = setTimeout(() => {
      this.persistChanges();
    }, 800);
  }

  private persistChanges() {
    const trimmedTitle = this.title.trim().length > 0 ? this.title.trim() : 'Untitled memo';
    const trimmedTag = this.tag.trim();
    const normalizedBlocks = cloneMemoBlocks(this.blocks);
    const previewContent = memoPreviewFromBlocks(normalizedBlocks);
    const preview = previewContent.length > 0 ? previewContent : 'Draft memo content.';

    if (this.memoId > 0) {
      const updatedList: Memo[] = this.memoList.map((memo: Memo) => {
        if (memo.id === this.memoId) {
          const updated: Memo = {
            id: memo.id,
            title: trimmedTitle,
            bodyPreview: preview,
            updatedAt: Date.now(),
            tag: trimmedTag.length > 0 ? trimmedTag : undefined,
            blocks: normalizedBlocks
          };
          return updated;
        }
        return memo;
      });
      this.memoList = updatedList;
    } else {
      const newId = generateNextMemoId(this.memoList);
      const newMemo: Memo = {
        id: newId,
        title: trimmedTitle,
        bodyPreview: preview,
        updatedAt: Date.now(),
        tag: trimmedTag.length > 0 ? trimmedTag : undefined,
        blocks: normalizedBlocks
      };
      this.memoList = [newMemo].concat(this.memoList);
      this.memoId = newId;
    }
    this.lastSavedMessage = 'Saved just now';
    this.autoSaveTimer = -1;
    setTimeout(() => {
      this.lastSavedMessage = 'Autosave enabled';
    }, 1200);
  }

  private flushPendingSave() {
    if (this.autoSaveTimer !== -1) {
      clearTimeout(this.autoSaveTimer);
      this.persistChanges();
    }
  }

  private navigateBack() {
    this.flushPendingSave();
    router.back();
  }

  private handleInsertTextBlock() {
    this.recordUndoState();
    const newBlock = createTextBlock(this.nextBlockId++, '');
    const insertIndex = this.blocks.findIndex((block: MemoBlock) => block.id === this.activeBlockId);
    const updatedBlocks: MemoBlock[] = [];
    if (insertIndex >= 0) {
      for (let i = 0; i < this.blocks.length; i++) {
        updatedBlocks.push(this.blocks[i]);
        if (i === insertIndex) {
          updatedBlocks.push(newBlock);
        }
      }
    } else {
      for (let i = 0; i < this.blocks.length; i++) {
        updatedBlocks.push(this.blocks[i]);
      }
      updatedBlocks.push(newBlock);
    }
    this.blocks = updatedBlocks;
    this.activeBlockId = newBlock.id;
    this.queueAutosave();
  }

  private async confirmBlockRemoval(blockId: number) {
    try {
      const action = await prompt.showDialog({
        title: 'Remove block?',
        message: 'This content will be deleted from the memo.',
        buttons: [
          { text: 'Cancel', color: '#666666' },
          { text: 'Remove', color: '#DD3B3B' }
        ]
      });
      if (action.index === 1) {
        this.deleteBlock(blockId);
      }
    } catch (error) {
      hilog.error(0x0, 'InstantNote', 'Dialog failed: %{public}s', JSON.stringify(error));
    }
  }

  private deleteBlock(blockId: number) {
    if (this.blocks.length === 1) {
      return;
    }
    this.recordUndoState();
    const remaining = this.blocks.filter((block: MemoBlock) => block.id !== blockId);
    if (remaining.length === 0) {
      remaining.push(createTextBlock(this.nextBlockId++, ''));
    }
    this.blocks = remaining;
    this.activeBlockId = remaining[remaining.length - 1].id;
    this.queueAutosave();
  }

  private async handleInsertPhoto() {
    try {
      const uri = await this.pickPhotoFromDevice();
      if (uri) {
        this.insertPhotoBlock(uri);
        return;
      }
    } catch (error) {
      hilog.error(0x0, 'InstantNote', 'Photo picker failed: %{public}s', JSON.stringify(error));
    }
    this.insertPhotoBlock();
  }

  private async pickPhotoFromDevice(): Promise<string | undefined> {
    const picker = new filePicker.PhotoViewPicker();
    const options = new filePicker.PhotoSelectOptions();
    options.MIMEType = filePicker.PhotoViewMIMETypes.IMAGE_TYPE;
    options.maxSelectNumber = 1;
    const result = await picker.select(options);
    if (result && result.photoUris && result.photoUris.length > 0) {
      return result.photoUris[0];
    }
    return undefined;
  }

  private insertPhotoBlock(fileUri?: string) {
    this.recordUndoState();
    let asset: MemoImageAsset | undefined = undefined;
    let uri: string | undefined = fileUri;
    if (!uri) {
      asset = PHOTO_ASSET_SEQUENCE[this.photoAssetIndex % PHOTO_ASSET_SEQUENCE.length];
      this.photoAssetIndex += 1;
    }
    const newBlock = createImageBlock(this.nextBlockId++, asset, uri);
    const insertIndex = this.blocks.findIndex((block: MemoBlock) => block.id === this.activeBlockId);
    const updatedBlocks: MemoBlock[] = [];
    if (insertIndex >= 0) {
      for (let i = 0; i < this.blocks.length; i++) {
        updatedBlocks.push(this.blocks[i]);
        if (i === insertIndex) {
          updatedBlocks.push(newBlock);
        }
      }
    } else {
      for (let i = 0; i < this.blocks.length; i++) {
        updatedBlocks.push(this.blocks[i]);
      }
      updatedBlocks.push(newBlock);
    }
    this.blocks = updatedBlocks;
    this.activeBlockId = newBlock.id;
    this.queueAutosave();
  }

  private onTextBlockChange(blockId: number, value: string) {
    this.recordUndoState();
    const updatedBlocks: MemoBlock[] = this.blocks.map((block: MemoBlock) => {
      if (block.type === 'text' && block.id === blockId) {
        return createTextBlock(block.id, value);
      }
      return block;
    });
    this.blocks = updatedBlocks;
    this.queueAutosave();
  }

  private setFocusedBlock(blockId: number) {
    this.activeBlockId = blockId;
    this.cleanupInactiveEmptyTextBlocks();
  }

  private cleanupInactiveEmptyTextBlocks() {
    const filtered = this.blocks.filter((block: MemoBlock) => {
      if (block.type === 'text' && block.id !== this.activeBlockId) {
        return block.content.trim().length > 0;
      }
      return true;
    });
    if (filtered.length === this.blocks.length) {
      return;
    }
    this.recordUndoState();
    this.blocks = filtered;
    if (!this.blocks.some((block: MemoBlock) => block.id === this.activeBlockId)) {
      this.activeBlockId = -1;
    }
    this.nextBlockId = getNextBlockId(this.blocks);
    this.queueAutosave();
  }

  private recordUndoState() {
    const snapshot = JSON.stringify(this.blocks);
    this.undoStack.push(snapshot);
    if (this.undoStack.length > 20) {
      this.undoStack.shift();
    }
    this.canUndo = this.undoStack.length > 0;
    this.redoStack = [];
    this.canRedo = false;
  }

  private undo() {
    if (!this.canUndo) {
      return;
    }
    const last = this.undoStack.pop();
    if (last !== undefined) {
      this.redoStack.push(JSON.stringify(this.blocks));
      this.restoreBlocksFromSnapshot(last);
      this.queueAutosave();
    }
    this.canUndo = this.undoStack.length > 0;
    this.canRedo = this.redoStack.length > 0;
  }

  private redo() {
    if (!this.canRedo) {
      return;
    }
    const next = this.redoStack.pop();
    if (next !== undefined) {
      this.undoStack.push(JSON.stringify(this.blocks));
      this.restoreBlocksFromSnapshot(next);
      this.queueAutosave();
    }
    this.canUndo = this.undoStack.length > 0;
    this.canRedo = this.redoStack.length > 0;
  }

  private restoreBlocksFromSnapshot(snapshot: string) {
    try {
      const parsed = JSON.parse(snapshot) as MemoBlock[];
      const restored: MemoBlock[] = parsed.map((block: MemoBlock) => {
        if (block.type === 'text') {
          return createTextBlock(block.id, block.content ? block.content : '');
        }
        return createImageBlock(block.id, block.asset);
      });
      this.blocks = restored;
      this.nextBlockId = getNextBlockId(restored);
      if (restored.length > 0) {
        this.activeBlockId = restored[0].id;
      }
    } catch (error) {
      this.blocks = [createTextBlock(1, '')];
      this.nextBlockId = 2;
      this.activeBlockId = 1;
    }
  }

  private resolveImageSource(block: ImageMemoBlock): Resource | string {
    if (block.uri && block.uri.length > 0) {
      return block.uri;
    }
    const asset = block.asset;
    if (asset === 'foreground') {
      return $r('app.media.foreground');
    }
    if (asset === 'startIcon') {
      return $r('app.media.startIcon');
    }
    return $r('app.media.background');
  }
}
