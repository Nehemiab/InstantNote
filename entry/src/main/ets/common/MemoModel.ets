export type MemoImageAsset = 'background' | 'foreground' | 'startIcon';

export interface TextMemoBlock {
  id: number;
  type: 'text';
  content: string;
}

export interface ImageMemoBlock {
  id: number;
  type: 'image';
  asset?: MemoImageAsset;
  uri?: string;
  caption?: string;
}

export type MemoBlock = TextMemoBlock | ImageMemoBlock;

export interface Memo {
  id: number;
  title: string;
  bodyPreview: string;
  updatedAt: number;
  tag?: string;
  blocks: MemoBlock[];
}

export const DEFAULT_MEMOS: Memo[] = [
  {
    id: 1,
    title: 'AI Systems Lecture',
    bodyPreview: 'Transformer math, attention maps and lab reminders...',
    updatedAt: Date.now() - 1000 * 60 * 20,
    tag: 'CS402',
    blocks: [
      createTextBlock(1, 'Transformer math, attention maps and lab reminders...'),
      createImageBlock(2, 'background'),
      createTextBlock(3, 'Lab 3 deliverable due Friday at noon.')
    ]
  },
  {
    id: 2,
    title: 'Modern History Review',
    bodyPreview: 'Photos from museum visit + summary bullets.',
    updatedAt: Date.now() - 1000 * 60 * 60 * 5,
    tag: 'HIST210',
    blocks: [
          createTextBlock(1, 'Photos from museum visit + summary bullets.'),
      createImageBlock(2, 'foreground'),
      createTextBlock(3, 'Remember to cite the new archive references.')
    ]
  },
  {
    id: 3,
    title: 'Chem Lab Prep',
    bodyPreview: 'Checklist for titration setup and reagent notes.',
    updatedAt: Date.now() - 1000 * 60 * 60 * 24,
    tag: 'CHEM130',
    blocks: [
      createTextBlock(1, 'Checklist for titration setup and reagent notes.'),
      createImageBlock(2, 'startIcon'),
      createTextBlock(3, 'Bring goggles, coat, and calibrate pH probe.')
    ]
  }
];

export const MEMO_STORAGE_KEY: string = 'memoList';

export function ensureMemoStoreInitialized(): void {
  if (!AppStorage.Has(MEMO_STORAGE_KEY)) {
    AppStorage.SetOrCreate(MEMO_STORAGE_KEY, DEFAULT_MEMOS);
  }
}

export function generateNextMemoId(memos: Memo[]): number {
  let highest = 0;
  for (let i = 0; i < memos.length; i++) {
    const memo = memos[i];
    if (memo.id > highest) {
      highest = memo.id;
    }
  }
  return highest + 1;
}

export function createTextBlock(id: number, content: string): TextMemoBlock {
  return {
    id: id,
    type: 'text',
    content: content
  };
}

export function createImageBlock(id: number, asset?: MemoImageAsset, uri?: string): ImageMemoBlock {
  return {
    id: id,
    type: 'image',
    asset: asset,
    uri: uri
  };
}

export function cloneMemoBlocks(blocks: MemoBlock[]): MemoBlock[] {
  return blocks.map((block: MemoBlock) => {
    if (block.type === 'text') {
      return {
        id: block.id,
        type: 'text',
        content: block.content
      } as TextMemoBlock;
    }
    return {
      id: block.id,
      type: 'image',
      asset: block.asset,
      uri: block.uri,
      caption: block.caption
    } as ImageMemoBlock;
  });
}

export function memoPreviewFromBlocks(blocks: MemoBlock[]): string {
  for (let i = 0; i < blocks.length; i++) {
    const block = blocks[i];
    if (block.type === 'text' && block.content.trim().length > 0) {
      return block.content.trim();
    }
  }
  return '';
}

export function getNextBlockId(blocks: MemoBlock[]): number {
  let highest = 0;
  for (let i = 0; i < blocks.length; i++) {
    const block = blocks[i];
    if (block.id > highest) {
      highest = block.id;
    }
  }
  return highest + 1;
}
