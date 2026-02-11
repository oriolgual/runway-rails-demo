import { Controller } from "@hotwired/stimulus";
import { createConsumer } from "@rails/actioncable";

export default class extends Controller {
  static values = {
    generationId: Number,
    status: String,
    generationType: String,
  };

  static targets = ["status", "output", "progress", "lastPolled"];

  connect() {
    // Only subscribe if the generation is not in a final state
    if (!this.isFinalState(this.statusValue)) {
      this.subscribe();
    }
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe();
    }
  }

  subscribe() {
    this.subscription = createConsumer().subscriptions.create(
      {
        channel: "GenerationChannel",
        generation_id: this.generationIdValue,
      },
      {
        received: (data) => {
          this.updateStatus(data);
        },
        connected: () => {},
        disconnected: () => {},
      },
    );
  }

  updateStatus(data) {
    // Update status badge
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = data.status.toUpperCase();
      this.statusTarget.className = this.getStatusClass(data.status);
    }

    // Update last polled timestamp if available
    if (this.hasLastPolledTarget && data.updated_at) {
      const date = new Date(data.updated_at);
      this.lastPolledTarget.textContent = date.toLocaleString();
    }

    // Handle different events
    switch (data.event) {
      case "succeeded":
        this.handleSuccess(data);
        break;
      case "failed":
        this.handleFailure(data);
        break;
      case "cancelled":
        this.handleCancellation(data);
        break;
      case "processing":
        this.handleProcessing(data);
        break;
    }

    // If we reached a final state, unsubscribe
    if (this.isFinalState(data.status)) {
      if (this.subscription) {
        this.subscription.unsubscribe();
      }
    }
  }

  handleSuccess(data) {
    if (this.hasProgressTarget) {
      this.progressTarget.innerHTML = `
        <div class="flex items-center gap-2">
          <p class="text-xs text-green-300">✓ Complete</p>
          <a href="/generations/${this.generationIdValue}" class="text-xs text-blue-400 hover:text-blue-300">View →</a>
        </div>
      `;
    }

    // If we're on the show page and have output target, render the output
    if (this.hasOutputTarget && data.output) {
      this.renderOutput(data.output);
    }

    // Show browser notification if permitted
    this.showNotification(
      "Generation Complete",
      "Your generation has finished successfully!",
    );
  }

  handleFailure(data) {
    if (this.hasProgressTarget) {
      this.progressTarget.innerHTML = `
        <p class="text-xs text-red-300">✗ ${data.failure || "Failed"}</p>
      `;
    }

    if (this.hasOutputTarget) {
      this.outputTarget.innerHTML = `
        <div class="bg-red-900/20 border border-red-800 rounded-lg p-4">
          <h2 class="text-lg font-semibold text-red-300 mb-2">Failed</h2>
          <p class="text-sm text-red-200">${data.failure || "Unknown error"}</p>
          ${data.failure_code ? `<p class="text-xs text-red-300 mt-1">Code: ${data.failure_code}</p>` : ""}
        </div>
      `;
    }

    this.showNotification(
      "Generation Failed",
      data.failure || "Your generation has failed",
    );
  }

  handleCancellation(data) {
    if (this.hasProgressTarget) {
      this.progressTarget.innerHTML = `
        <p class="text-xs text-slate-400">✗ Cancelled</p>
      `;
    }
  }

  handleProcessing(data) {
    if (this.hasProgressTarget) {
      this.progressTarget.innerHTML = `
        <div class="flex items-center gap-2">
          <p class="text-xs text-blue-300">
            <span class="animate-pulse">⏳</span> Processing...
          </p>
          <a href="/generations/${this.generationIdValue}" class="text-xs text-blue-400 hover:text-blue-300">View →</a>
        </div>
      `;
    }

    // Update the output area if on show page to show processing state
    if (
      this.hasOutputTarget &&
      !this.outputTarget.querySelector("video, audio")
    ) {
      this.outputTarget.innerHTML = `
        <div class="mb-6">
          <div class="bg-blue-900/20 border border-blue-800 rounded-lg p-8 text-center">
            <div class="inline-flex items-center justify-center w-16 h-16 rounded-full bg-blue-800 mb-4">
              <span class="text-3xl animate-pulse">⚙️</span>
            </div>
            <h3 class="text-lg font-semibold text-blue-300 mb-2">Processing Your Generation</h3>
            <p class="text-sm text-blue-200 mb-4">Your content is being generated. This may take a few minutes.</p>
            <div class="inline-flex items-center gap-2 text-xs text-blue-400">
              <div class="w-2 h-2 rounded-full bg-blue-400 animate-pulse"></div>
              <span>Status updates automatically...</span>
            </div>
          </div>
        </div>
      `;
    }
  }

  renderOutput(output) {
    if (!output || !this.hasOutputTarget) return;

    // Handle both array and object output formats
    const urls = Array.isArray(output)
      ? output
      : output.url
        ? [output.url]
        : [output];

    const outputHtml = urls.map((url) => this.createMediaElement(url)).join("");

    this.outputTarget.innerHTML = `
      <div class="mb-6">
        <h2 class="text-lg font-semibold text-slate-200 mb-4">Output</h2>
        ${outputHtml}
      </div>
    `;
  }

  createMediaElement(url) {
    const isVideo = this.isVideoGeneration();
    const isAudio = this.isAudioGeneration();

    if (isVideo) {
      return `
        <div class="mb-4">
          <video controls class="w-full rounded-lg bg-black max-h-[600px]">
            <source src="${url}" type="video/mp4">
            Your browser does not support the video tag.
          </video>
          <div class="mt-2">
            <a href="${url}" download class="text-sm text-slate-400 hover:text-slate-300">
              ⬇ Download
            </a>
          </div>
        </div>
      `;
    } else if (isAudio) {
      return `
        <div class="mb-4">
          <audio controls class="w-full">
            <source src="${url}" type="audio/mpeg">
            Your browser does not support the audio tag.
          </audio>
          <div class="mt-2">
            <a href="${url}" download class="text-sm text-slate-400 hover:text-slate-300">
              ⬇ Download
            </a>
          </div>
        </div>
      `;
    } else {
      return `
        <div class="mb-4">
          <a href="${url}" target="_blank" rel="noopener noreferrer" class="text-blue-400 hover:text-blue-300 break-all">
            ${url}
          </a>
          <div class="mt-2">
            <a href="${url}" download class="text-sm text-slate-400 hover:text-slate-300">
              ⬇ Download
            </a>
          </div>
        </div>
      `;
    }
  }

  isVideoGeneration() {
    const videoTypes = [
      "text_to_video",
      "image_to_video",
      "character_performance",
    ];
    return videoTypes.includes(this.generationTypeValue);
  }

  isAudioGeneration() {
    const audioTypes = [
      "sound_effect",
      "speech_to_speech",
      "text_to_speech",
      "voice_dubbing",
      "voice_isolation",
    ];
    return audioTypes.includes(this.generationTypeValue);
  }

  getStatusClass(status) {
    const classes = "text-xs px-3 py-1 rounded ";
    switch (status) {
      case "succeeded":
        return classes + "bg-green-900 text-green-200";
      case "failed":
        return classes + "bg-red-900 text-red-200";
      case "processing":
        return classes + "bg-blue-900 text-blue-200";
      case "cancelled":
        return classes + "bg-slate-700 text-slate-300";
      default:
        return classes + "bg-slate-700 text-slate-300";
    }
  }

  isFinalState(status) {
    return ["succeeded", "failed", "cancelled"].includes(status);
  }

  showNotification(title, body) {
    if ("Notification" in window && Notification.permission === "granted") {
      new Notification(title, { body, icon: "/favicon.ico" });
    } else if (
      "Notification" in window &&
      Notification.permission !== "denied"
    ) {
      Notification.requestPermission().then((permission) => {
        if (permission === "granted") {
          new Notification(title, { body, icon: "/favicon.ico" });
        }
      });
    }
  }
}
