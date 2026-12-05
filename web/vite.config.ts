import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// Port 3000 (API_CONTRACT.md §1). Les services Auth (8001) et Surveillance (8002)
// sont appelés directement ; leur CORS autorise http://localhost:3000.
export default defineConfig({
  plugins: [react()],
  server: { port: 3000, strictPort: true },
  preview: { port: 3000, strictPort: true },
})
