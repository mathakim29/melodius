<script>
  import { onMount } from 'svelte';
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
  let notice = $state('');
  let noticeType = $state('info');
  let checkInFlight = false;
  let noticeTimer;
  const selectedFile = $derived(sourceFiles?.[0] ?? null);

  function toast(message, type = 'error') {
    notice = message;
    noticeType = type;
    clearTimeout(noticeTimer);
    noticeTimer = setTimeout(() => (notice = ''), 5000);
  }

  async function checkApi() {
    if (checkInFlight) return;
    checkInFlight = true;
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 4000);
    try {
      const response = await fetch(`${API_BASE}/health`, { signal: controller.signal });
      const wasOffline = !apiOnline;
      apiOnline = response.ok;
      if (response.ok && wasOffline && !checkingApi) toast('API reconnected', 'success');
      if (!response.ok && !wasOffline) toast(`API connection lost (${response.status}). Retrying automatically…`, 'error');
    } catch {
      const wasOnline = apiOnline;
      apiOnline = false;
      if (wasOnline) toast('API connection lost. Retrying automatically…', 'error');
    } finally {
      clearTimeout(timeout);
      checkingApi = false;
      checkInFlight = false;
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
      let result;
      try { result = await response.json(); }
      catch { result = {}; }
      if (!response.ok) {
        const detail = typeof result.detail === 'string' ? result.detail : 'Transcription failed. Please try again.';
        throw new Error(detail);
      }
      if (!result.file) throw new Error('The API response did not include a MIDI file.');
      midiUrl = result.file.startsWith('http') ? result.file : `${API_BASE}${result.file}`;
      toast('MIDI ready', 'success');
    } catch (error) {
      toast(error.message || 'Could not reach the API. Check that the server is running.', 'error');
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
  <div class="brand flex items-center justify-center mb-6 sm:mb-8">
    <img src="logo2.png" alt="Melodius" />
  </div>

  <section class="oxygen-panel p-6 sm:p-8">
    <header class="app-header">
      <div>
        <p class="intro">Turn an audio file or URL into a playable piano roll.</p>
      </div>
      <span class="api-badge" class:online={apiOnline} class:waiting={checkingApi && !apiOnline}>
        <span class="api-dot"></span>
        {checkingApi ? 'connecting' : apiOnline ? 'api online' : 'api offline'}
      </span>
    </header>

    {#if notice}
      <div class="terminal-notice" class:error={noticeType === 'error'} class:success={noticeType === 'success'} role="status" aria-live="polite">
        <span class="notice-prompt" aria-hidden="true">›</span>
        <span>{notice}</span>
        <button type="button" class="notice-close" aria-label="Dismiss message" onclick={() => (notice = '')}>×</button>
      </div>
    {/if}

    <form onsubmit={(event) => { event.preventDefault(); transcribe(); }} class="space-y-4">
      <fieldset class="oxygen-fieldset space-y-3">
        <legend class="oxygen-legend">Transcription</legend>

        <div class="source-options flex gap-5 text-xs text-[#bdc3c7]" role="radiogroup" aria-label="Audio source">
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
  class="file-drop oxygen-input flex w-full cursor-pointer flex-col items-center justify-center border border-dashed px-6 py-10 text-center text-sm transition-colors {isDragging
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
              class="download-link oxygen-btn inline-flex items-center px-3 py-1 text-xs text-[#3daee9] hover:text-[#eff0f1]"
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

  .brand img { display: block; width: min(100%, 280px); height: auto; }
  .app-header { display: flex; align-items: flex-start; justify-content: space-between; gap: 16px; margin-bottom: 22px; }
  .eyebrow { margin: 0 0 8px; color: #7f8c8d; font-size: 10px; letter-spacing: .14em; text-transform: uppercase; }
  .app-header h1 { margin: 0; color: #eff0f1; font-size: clamp(1.25rem, 4vw, 1.65rem); font-weight: 600; letter-spacing: -.03em; }
  .intro { margin: 7px 0 0; color: #95a5a6; font-size: 12px; line-height: 1.5; }

  .api-badge {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 3px 9px;
    border: 1px solid #434b56;
    border-radius: 4px;
    background: linear-gradient(180deg, #2b3038 0%, #22262d 100%);
    box-shadow:
      inset 0 1px 0 rgba(255, 255, 255, 0.08),
      0 1px 2px rgba(0, 0, 0, 0.35);
    color: #9aa3b0;
    font-family: "Oxygen", "Noto Sans", "DejaVu Sans", ui-sans-serif, system-ui, sans-serif;
    font-size: 11px;
    font-weight: 600;
    line-height: 1.2;
    letter-spacing: 0.02em;
    text-transform: lowercase;
    white-space: nowrap;
  }

  .api-dot {
    flex: none;
    width: 7px;
    height: 7px;
    border-radius: 50%;
    background: radial-gradient(circle at 35% 35%, #f07d7d, #c93b3b 70%);
    box-shadow:
      inset 0 1px 1px rgba(255, 255, 255, 0.3),
      0 0 5px rgba(201, 59, 59, 0.55);
  }

  /* ---- online ---- */
  .api-badge.online {
    border-color: #2f6b4f;
    color: #b8e6cd;
    background: linear-gradient(180deg, #24362e 0%, #1d2b24 100%);
    box-shadow:
      inset 0 1px 0 rgba(120, 220, 170, 0.14),
      0 1px 2px rgba(0, 0, 0, 0.35);
  }

  .api-badge.online .api-dot {
    background: radial-gradient(circle at 35% 35%, #8ef0b5, #2eb86d 70%);
    box-shadow:
      inset 0 1px 1px rgba(255, 255, 255, 0.4),
      0 0 6px rgba(46, 184, 109, 0.65);
  }

  /* ---- waiting / connecting ---- */
  .api-badge.waiting {
    border-color: #3a648a;
    color: #b7daf7;
    background: linear-gradient(180deg, #23303d 0%, #1c2630 100%);
    box-shadow:
      inset 0 1px 0 rgba(100, 181, 246, 0.15),
      0 1px 2px rgba(0, 0, 0, 0.35);
  }

  .api-badge.waiting .api-dot {
    background: radial-gradient(circle at 35% 35%, #82c8ff, #3daee9 70%);
    box-shadow:
      inset 0 1px 1px rgba(255, 255, 255, 0.4),
      0 0 6px rgba(61, 174, 233, 0.65);
    animation: oxygen-pulse 1.2s ease-in-out infinite;
  }

  @keyframes oxygen-pulse {
    0%, 100% {
      opacity: 1;
      transform: scale(1);
    }
    50% {
      opacity: 0.45;
      transform: scale(0.85);
    }
  }



  .terminal-notice { display: flex; align-items: flex-start; gap: 9px; margin: 0 0 16px; padding: 10px 12px; border: 1px solid #454b50; border-left: 2px solid #3daee9; border-radius: 4px; background: #191c1e; color: #cbd1d5; box-shadow: inset 0 1px 0 rgba(255,255,255,.025); font-size: 11px; line-height: 1.5; overflow-wrap: anywhere; }
  .terminal-notice.error { border-left-color: #e57970; }
  .terminal-notice.success { border-left-color: #3daee9; }
  .notice-prompt { flex: none; color: #3daee9; font-weight: 700; }
  .terminal-notice.error .notice-prompt { color: #e57970; }
  .notice-close { margin: -4px -4px -4px auto; padding: 0 4px; border: 0; background: transparent; color: #7f8c8d; font-size: 18px; line-height: 1.2; cursor: pointer; }
  .notice-close:hover { color: #eff0f1; }
  @keyframes pulse { 50% { opacity: .35; } }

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

  @media (max-width: 540px) {
    main { padding-top: max(20px, env(safe-area-inset-top)); padding-bottom: max(24px, env(safe-area-inset-bottom)); }
    .oxygen-panel { padding: 16px; }
    .app-header { flex-direction: column-reverse; gap: 12px; margin-bottom: 18px; }
    .api-badge { margin-top: 0; }
    .oxygen-fieldset { padding: 12px; }
    .oxygen-legend { font-size: 11px; }
    .source-options { gap: 16px; }
    .file-drop { min-height: 130px; padding: 20px 12px; overflow-wrap: anywhere; }
    .download-link { max-width: 130px; white-space: nowrap; }
  }
</style>
