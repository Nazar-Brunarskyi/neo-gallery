export type RandomNumberState =
  | { status: 'idle' }
  | { status: 'asking' }
  | { status: 'answered'; value: number }
  | { status: 'failed'; message: string };
