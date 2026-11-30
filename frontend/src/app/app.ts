import { Component, inject } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { Store } from './store';

@Component({
  imports: [RouterOutlet],
  selector: 'app-root',
  templateUrl: './app.html',
})
export class App {
  readonly store = inject(Store);
}
