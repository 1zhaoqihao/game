import React from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
const App = new URLSearchParams(location.search).has('shrine')
  ? (await import('./shrine/App.jsx')).default
  : (await import('./App.jsx')).default

createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
)
