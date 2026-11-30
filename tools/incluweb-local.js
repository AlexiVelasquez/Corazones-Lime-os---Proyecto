// Local demo entry: uses Incluweb's tools without the remote authorization entry.
// Kept separate from the upstream widget and its demo page styles.
import styles from 'incluweb/style.css?inline';
import regularFont from '@fontsource/atkinson-hyperlegible/400.css?inline';
import boldFont from '@fontsource/atkinson-hyperlegible/700.css?inline';
import lexendRegular from '@fontsource/lexend/400.css?inline';
import lexendBold from '@fontsource/lexend/700.css?inline';
import { initializeWidget } from 'incluweb/main';
import { connectAppearance } from 'incluweb/remote-config';

function start() {
  if (window.__incluwebLoaded) return;
  window.__incluwebLoaded = true;
  const style = document.createElement('style');
  style.id = 'incluweb-styles';
  style.textContent = regularFont + boldFont + lexendRegular + lexendBold + styles;
  document.head.appendChild(style);
  initializeWidget();
  const widget = document.querySelector('accessibility-widget');
  connectAppearance(widget).apply({
    color: '#006a3b',
    position: 'bottom-right',
    size: 'medium',
    shape: 'circle',
    label: 'Accesibilidad',
    showLabel: false,
  });
  // Keep local positioning after the widget's managed appearance styles.
  const layout = document.createElement('style');
  layout.textContent = `
    .accessibility-container {
      left: auto !important;
      right: var(--accessibility-edge, 24px) !important;
      bottom: var(--accessibility-bottom, 24px) !important;
    }
    .accessibility-panel {
      left: auto !important;
      right: 0 !important;
      bottom: 72px !important;
      width: min(var(--a11y-panel-width, 600px), calc(100vw - 48px)) !important;
      max-width: calc(100vw - 48px) !important;
      max-height: calc(100dvh - var(--accessibility-bottom, 24px) - 88px) !important;
      overflow-y: auto;
    }
    @media (max-width: 900px) {
      .reader-dock {
        bottom: calc(var(--accessibility-bottom, 96px) + 76px) !important;
        max-height: calc(100dvh - var(--accessibility-bottom, 96px) - 92px);
      }
    }
  `;
  widget.shadowRoot.appendChild(layout);
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', start, { once: true });
} else {
  start();
}
