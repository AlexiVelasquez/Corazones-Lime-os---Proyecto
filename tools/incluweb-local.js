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
  connectAppearance(document.querySelector('accessibility-widget')).apply({
    color: '#006a3b',
    position: 'bottom-left',
    size: 'medium',
    shape: 'circle',
    label: 'Accesibilidad',
    showLabel: false,
  });
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', start, { once: true });
} else {
  start();
}
