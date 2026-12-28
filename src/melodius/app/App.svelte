<script>
  import { onMount } from 'svelte';
  import Toastify from 'toastify-js';
  import PianoRollPlayer from './PianoRollPlayer.svelte';

  const API_BASE = '';
  let player;
  let sourceUrl = $state('');
  let sourceMode = $state('file');
  let sourceFiles = $state();
  let isDragging = $state(false);
  let midiUrl = $state('');
  let busy = $state(false);
  let apiOnline = $state(false);
  let checkingApi = $state(true);
  const selectedFile = $derived(sourceFiles?.[0] ?? null);

  function toast(message, type = 'error') {
    Toastify({
      text: message,
      duration: 4500,
      gravity: 'bottom',
      position: 'right',
      close: true,
      style: type === 'error'
        ? {
            background: '#232629',
            color: '#eff0f1',
            border: '1px solid #454b50',
            borderLeft: '2px solid #e74c3c',
            boxShadow: '0 4px 12px rgba(0,0,0,0.5)',
            fontFamily: "'JetBrains Mono', monospace",
            fontSize: '12px'
          }
        : {
            background: '#232629',
            color: '#eff0f1',
            border: '1px solid #454b50',
            borderLeft: '2px solid #3daee9',
            boxShadow: '0 4px 12px rgba(0,0,0,0.5)',
            fontFamily: "'JetBrains Mono', monospace",
            fontSize: '12px'
          }
    }).showToast();
  }

  async function checkApi() {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 2500);
    try {
      const response = await fetch(`${API_BASE}/health`, { signal: controller.signal });
      const wasOffline = !apiOnline;
      apiOnline = response.ok;
      if (response.ok && wasOffline && !checkingApi) toast('API reconnected', 'success');
    } catch {
      apiOnline = false;
    } finally {
      clearTimeout(timeout);
      checkingApi = false;
    }
  }

  async function transcribe() {
    if (sourceMode === 'file' && !selectedFile) return toast('Choose an audio file.');
    if (sourceMode === 'url' && !sourceUrl.trim()) return toast('Enter an audio or video URL.');
    if (!apiOnline) return toast('The API is offline. Waiting for it to reconnect.');
    busy = true;
    midiUrl = '';
    try {
      const body = new FormData();
      const endpoint = sourceMode === 'file' ? '/transcribe/upload' : '/transcribe';
      if (sourceMode === 'file') body.append('file', selectedFile);
      else body.append('url', sourceUrl.trim());
      const response = await fetch(`${API_BASE}${endpoint}`, { method: 'POST', body });
      const result = await response.json();
      if (!response.ok) throw new Error(result.detail || 'Transcription failed');
      midiUrl = result.file.startsWith('http') ? result.file : `${API_BASE}${result.file}`;
      toast('MIDI ready', 'success');
    } catch (error) {
      toast(error.message || 'Could not reach the API.');
    } finally {
      busy = false;
    }
  }

  function handleDrop(event) {
    event.preventDefault();
    isDragging = false;
    const files = event.dataTransfer?.files;
    if (files?.length) sourceFiles = files;
  }

  onMount(() => {
    checkApi();
    const interval = setInterval(checkApi, 3000);
    return () => clearInterval(interval);
  });
</script>

<svelte:head>
  <title>Melodius</title>
  <meta name="description" content="Turn songs into playable MIDI piano rolls" />
  <link rel="preconnect" href="https://fonts.googleapis.com" />
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin="anonymous" />
  <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;600;700&display=swap" rel="stylesheet" />
</svelte:head>

<main class="min-h-screen px-4 py-12 text-[#eff0f1] mx-auto max-w-3xl font-mono">
  <div class="flex items-center justify-center mb-8">
    <img src="logo2.png" alt="Melodius" />
  </div>

  <section class="oxygen-panel p-6 sm:p-8">
    <!-- <header class="mb-6">
      <div class="flex items-center justify-between">
        <p class="text-xs uppercase tracking-[0.3em] text-[#bdc3c7]">melodius</p>
        <span class="flex items-center gap-2 text-[10px] uppercase tracking-widest text-[#7f8c8d]">
          <span class:animate-pulse={!apiOnline} class={`h-2 w-2 rounded-full ${apiOnline ? 'bg-[#3daee9]' : 'bg-[#454b50]'}`}></span>
          {checkingApi ? 'connecting' : apiOnline ? 'api online' : 'api offline'}
        </span>
      </div>
      <h1 class="mt-3 text-2xl font-semibold tracking-tight text-[#eff0f1]">Hear the melody</h1>
      <p class="mt-2 text-xs text-[#95a5a6]">Paste a song URL and turn its melody into a playable piano roll.</p>
    </header> -->

    <form onsubmit={(event) => { event.preventDefault(); transcribe(); }} class="space-y-4">
      <fieldset class="oxygen-fieldset space-y-3">
        <legend class="oxygen-legend">Transcription</legend>

        <div class="flex gap-5 text-xs text-[#bdc3c7]" role="radiogroup" aria-label="Audio source">
          <label class="flex cursor-pointer items-center gap-2">
            <input bind:group={sourceMode} type="radio" value="file" class="accent-[#3daee9]" />
            Upload file
          </label>
          <label class="flex cursor-pointer items-center gap-2">
            <input bind:group={sourceMode} type="radio" value="url" class="accent-[#3daee9]" />
            URL
          </label>
        </div>

        {#if sourceMode === 'file'}
        <label
  ondragover={(e) => {
    e.preventDefault();
    isDragging = true;
  }}
  ondragleave={() => (isDragging = false)}
  ondrop={handleDrop}
  class="oxygen-input flex w-full cursor-pointer flex-col items-center justify-center border border-dashed px-6 py-10 text-center text-sm transition-colors {isDragging
    ? 'border-[#3daee9] bg-[#3daee9]/10 text-[#eff0f1]'
    : 'border-[#7f8c8d] text-[#eff0f1] hover:border-[#3daee9]'}"
>
  <input
    bind:files={sourceFiles}
    type="file"
    accept="audio/*"
    class="sr-only"
  />

  {#if selectedFile}
    <span class="font-medium text-[#eff0f1]">{selectedFile.name}</span>
    <span class="mt-1 text-xs text-[#7f8c8d]">
      {(selectedFile.size / (1024 * 1024)).toFixed(2)} MB — click or drop to replace
    </span>
  {:else}
    <span class="text-[#eff0f1]">Drop audio file here or click to browse</span>
    <span class="mt-1 text-xs text-[#7f8c8d]">Accepts audio/*</span>
  {/if}
</label>
        {:else}
        <label class="block space-y-2">
          <span class="text-xs font-medium text-[#bdc3c7]">Audio or video URL</span>
          <input
            bind:value={sourceUrl}
            type="url"
            placeholder="https://..."
            class="oxygen-input w-full px-3 py-2 text-sm text-[#eff0f1] placeholder-[#7f8c8d]"
          />
        </label>
        {/if}

        <button
          type="submit"
          disabled={busy || !apiOnline}
          class="oxygen-btn w-full px-4 py-2.5 text-sm font-semibold disabled:cursor-not-allowed disabled:opacity-50"
        >
          {busy ? 'Transcribing...' : !apiOnline ? 'Waiting for API...' : 'Transcribe melody'}
        </button>
      </fieldset>
    </form>

    {#if midiUrl}
        <fieldset class="oxygen-fieldset mt-6 space-y-3">
          <legend class="oxygen-legend flex items-center gap-3">
            <span>Piano roll</span>
            <a
              href={midiUrl}
              download
              class="oxygen-btn inline-flex items-center px-3 py-1 text-xs text-[#3daee9] hover:text-[#eff0f1]"
            >
              Download MIDI
            </a>
          </legend>

          <div class="overflow-hidden rounded border border-[#3a3f44] bg-[#16181a] shadow-[inset_0_1px_3px_rgba(0,0,0,0.6)]">
            <PianoRollPlayer
              bind:this={player}
              midi={midiUrl}
              soundfont={true}
              sfPicker={false}
              midiPicker={false}
              height={320}
              onerror={(event) => toast(event.message || 'Piano roll error')}
            />
          </div>
        </fieldset>

    {/if}
  </section>
</main>

<style>
  :global(:root) {
    --accent: #3daee9;
    --accent-rgb: 61, 174, 233;
  }

  :global(body) {
    position: relative;
    margin: 0;
    min-height: 100vh;
    background-color: #1b1e20;
    color: #eff0f1;
    font-family: 'JetBrains Mono', ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
  }

  :global(body::before) {
    content: "";
    position: fixed;
    top: 0;
    left: 0;
    width: 100%;
    height: 100%;
    background-image: url("/bg.jpg");
    background-size: cover;
    background-position: center;
    background-repeat: no-repeat;
    opacity: 0.2;
    z-index: -1;
    filter: grayscale(100%);
  }

  .oxygen-panel {
    background: #232629;
    border: 1px solid #3a3f44;
    border-radius: 6px;
    box-shadow: 0 2px 6px rgba(0, 0, 0, 0.45), inset 0 1px 0 rgba(255, 255, 255, 0.06);
  }

  .oxygen-fieldset {
    background: #232629;
    border: 1px solid #3a3f44;
    border-radius: 6px;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.04);
    padding: 16px;
  }

  .oxygen-legend {
    padding: 0 8px;
    font-size: 0.75rem;
    font-weight: 600;
    color: #bdc3c7;
    letter-spacing: 0.03em;
  }

  .oxygen-input {
    background: #16181a;
    border: 1px solid #454b50;
    border-radius: 4px;
    box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.5);
    transition: border-color 0.15s, box-shadow 0.15s;
  }

  .oxygen-input:focus {
    outline: none;
    border-color: var(--accent);
    box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.5), 0 0 0 1px rgba(var(--accent-rgb), 0.45);
  }

  .oxygen-btn {
    background: linear-gradient(to bottom, #3d4247, #2b2f33);
    border: 1px solid #181a1c;
    color: #eff0f1;
    border-radius: 4px;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.1), 0 1px 2px rgba(0, 0, 0, 0.3);
    transition: all 0.15s;
  }

  .oxygen-btn:hover:not(:disabled) {
    background: linear-gradient(to bottom, #474d53, #32373c);
    border-color: var(--accent);
  }

  .oxygen-btn:active:not(:disabled) {
    background: linear-gradient(to bottom, #262a2e, #2e3338);
    box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.4);
  }
</style>
