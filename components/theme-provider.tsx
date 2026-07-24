"use client"

import type * as React from "react"
import { ClientThemeProvider } from "@wrksz/themes/client"

export function ThemeProvider({ children, ...props }: React.ComponentProps<typeof ClientThemeProvider>) {
  return <ClientThemeProvider {...props}>{children}</ClientThemeProvider>
}
