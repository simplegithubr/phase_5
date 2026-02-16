# Frontend WebSocket Integration Guide

## Overview

This guide shows how to integrate real-time task updates into your Next.js frontend using WebSocket.

## Installation

No additional dependencies needed! The WebSocket client uses the browser's native WebSocket API.

## Setup

### 1. Add WebSocket Client

Copy `websocket-client.ts` to your frontend:

```
frontend/
├── lib/
│   └── websocket-client.ts  ← Add this file
```

### 2. Add Environment Variable

Add to `frontend/.env.local`:

```env
NEXT_PUBLIC_WS_URL=ws://localhost:8004/ws
```

For production:
```env
NEXT_PUBLIC_WS_URL=wss://your-domain.com/ws
```

## Usage

### Option 1: Using React Hook (Recommended)

```typescript
'use client';

import { useWebSocket } from '@/lib/websocket-client';
import { useAuth } from '@/hooks/useAuth';
import { useTaskStore } from '@/store/taskStore';

export default function TasksPage() {
  const { user } = useAuth();
  const { refreshTasks, updateTask, addTask, removeTask } = useTaskStore();

  // Connect to WebSocket
  const { isConnected } = useWebSocket({
    userId: user?.id || '',
    token: user?.token,
    onConnect: () => {
      console.log('✓ Connected to real-time updates');
    },
    onDisconnect: () => {
      console.log('✗ Disconnected from real-time updates');
    },
    onTaskUpdate: (event) => {
      console.log('📡 Task update:', event);

      // Handle different event types
      switch (event.event_type) {
        case 'task.created':
          // Refresh tasks or add new task to list
          refreshTasks();
          break;

        case 'task.updated':
          // Update specific task
          updateTask(event.task_id, event.updated_fields);
          break;

        case 'task.completed':
          // Mark task as completed
          updateTask(event.task_id, { is_complete: true });
          break;

        case 'task.deleted':
          // Remove task from list
          removeTask(event.task_id);
          break;
      }
    },
    onError: (error) => {
      console.error('WebSocket error:', error);
    },
  });

  return (
    <div>
      {/* Connection indicator */}
      <div className="flex items-center gap-2">
        <div className={`w-2 h-2 rounded-full ${isConnected ? 'bg-green-500' : 'bg-red-500'}`} />
        <span className="text-sm text-gray-600">
          {isConnected ? 'Live updates active' : 'Reconnecting...'}
        </span>
      </div>

      {/* Your tasks UI */}
      <TaskList />
    </div>
  );
}
```

### Option 2: Using WebSocket Client Directly

```typescript
import WebSocketClient from '@/lib/websocket-client';

// Create client
const wsClient = new WebSocketClient({
  url: 'ws://localhost:8004/ws',
  userId: 'user-123',
  token: 'jwt-token',
  onConnect: () => console.log('Connected'),
  onTaskUpdate: (event) => {
    console.log('Task update:', event);
    // Handle update
  },
});

// Connect
wsClient.connect();

// Later: disconnect
wsClient.disconnect();
```

## Integration with State Management

### Zustand Example

```typescript
// store/taskStore.ts
import { create } from 'zustand';

interface Task {
  id: string;
  title: string;
  is_complete: boolean;
  // ... other fields
}

interface TaskStore {
  tasks: Task[];
  setTasks: (tasks: Task[]) => void;
  addTask: (task: Task) => void;
  updateTask: (id: string, updates: Partial<Task>) => void;
  removeTask: (id: string) => void;
  refreshTasks: () => Promise<void>;
}

export const useTaskStore = create<TaskStore>((set, get) => ({
  tasks: [],

  setTasks: (tasks) => set({ tasks }),

  addTask: (task) => set((state) => ({
    tasks: [...state.tasks, task]
  })),

  updateTask: (id, updates) => set((state) => ({
    tasks: state.tasks.map((task) =>
      task.id === id ? { ...task, ...updates } : task
    )
  })),

  removeTask: (id) => set((state) => ({
    tasks: state.tasks.filter((task) => task.id !== id)
  })),

  refreshTasks: async () => {
    // Fetch tasks from API
    const response = await fetch('/api/tasks');
    const tasks = await response.json();
    set({ tasks });
  },
}));
```

### React Context Example

```typescript
// context/WebSocketContext.tsx
'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import WebSocketClient, { TaskUpdateEvent } from '@/lib/websocket-client';

interface WebSocketContextType {
  isConnected: boolean;
  lastUpdate: TaskUpdateEvent | null;
}

const WebSocketContext = createContext<WebSocketContextType>({
  isConnected: false,
  lastUpdate: null,
});

export function WebSocketProvider({ children, userId, token }: {
  children: React.ReactNode;
  userId: string;
  token?: string;
}) {
  const [isConnected, setIsConnected] = useState(false);
  const [lastUpdate, setLastUpdate] = useState<TaskUpdateEvent | null>(null);

  useEffect(() => {
    const client = new WebSocketClient({
      url: process.env.NEXT_PUBLIC_WS_URL || 'ws://localhost:8004/ws',
      userId,
      token,
      onConnect: () => setIsConnected(true),
      onDisconnect: () => setIsConnected(false),
      onTaskUpdate: (event) => setLastUpdate(event),
    });

    client.connect();

    return () => client.disconnect();
  }, [userId, token]);

  return (
    <WebSocketContext.Provider value={{ isConnected, lastUpdate }}>
      {children}
    </WebSocketContext.Provider>
  );
}

export const useWebSocketContext = () => useContext(WebSocketContext);
```

## UI Components

### Connection Status Indicator

```typescript
// components/ConnectionStatus.tsx
'use client';

import { useWebSocket } from '@/lib/websocket-client';

export function ConnectionStatus({ userId, token }: { userId: string; token?: string }) {
  const { isConnected } = useWebSocket({
    userId,
    token,
    onTaskUpdate: () => {}, // Handle in parent component
  });

  return (
    <div className="flex items-center gap-2 px-3 py-1 rounded-full bg-gray-100">
      <div className={`w-2 h-2 rounded-full animate-pulse ${
        isConnected ? 'bg-green-500' : 'bg-red-500'
      }`} />
      <span className="text-xs font-medium text-gray-700">
        {isConnected ? 'Live' : 'Offline'}
      </span>
    </div>
  );
}
```

### Toast Notification for Updates

```typescript
// components/TaskUpdateToast.tsx
'use client';

import { useWebSocket } from '@/lib/websocket-client';
import { toast } from 'sonner'; // or your toast library

export function TaskUpdateToast({ userId, token }: { userId: string; token?: string }) {
  useWebSocket({
    userId,
    token,
    onTaskUpdate: (event) => {
      switch (event.event_type) {
        case 'task.created':
          toast.success(`New task: ${event.title}`);
          break;
        case 'task.completed':
          toast.success('Task completed!');
          break;
        case 'task.deleted':
          toast.info('Task deleted');
          break;
      }
    },
  });

  return null; // This component doesn't render anything
}
```

## Testing

### 1. Test WebSocket Connection

```typescript
// Test in browser console
const ws = new WebSocket('ws://localhost:8004/ws?user_id=test-user');
ws.onopen = () => console.log('Connected');
ws.onmessage = (e) => console.log('Message:', e.data);
```

### 2. Test with Real Backend

1. Start backend and WebSocket service
2. Create a task via API
3. Check browser console for WebSocket message
4. Verify UI updates automatically

## Troubleshooting

### WebSocket connection fails

**Check WebSocket service is running:**
```bash
kubectl get pods -l app=websocket-service
kubectl port-forward svc/websocket-service 8004:8004
```

**Check browser console for errors:**
- CORS issues: Ensure WebSocket service allows your origin
- Connection refused: Verify WebSocket URL is correct

### Not receiving updates

**Check WebSocket is connected:**
```typescript
console.log('Connected:', wsClient.isConnected());
```

**Check backend is publishing events:**
```bash
kubectl logs -l app=backend -c backend | grep "publish"
```

**Check WebSocket service logs:**
```bash
kubectl logs -l app=websocket-service -c websocket-service -f
```

### Multiple tabs/windows

Each tab will have its own WebSocket connection. This is normal and supported. All tabs for the same user will receive the same updates.

## Production Considerations

### 1. Authentication

Add JWT token verification in WebSocket service:

```python
def verify_token(token: str) -> Optional[str]:
    """Verify JWT and return user_id"""
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
        return payload.get("sub")
    except:
        return None
```

### 2. HTTPS/WSS

Use secure WebSocket (wss://) in production:

```env
NEXT_PUBLIC_WS_URL=wss://your-domain.com/ws
```

### 3. Reconnection Strategy

The client automatically reconnects with exponential backoff. You can customize:

```typescript
const client = new WebSocketClient({
  // ...
  reconnectInterval: 5000, // 5 seconds
});
```

### 4. Error Handling

Add error boundaries and fallback UI:

```typescript
<ErrorBoundary fallback={<div>WebSocket error</div>}>
  <TasksPage />
</ErrorBoundary>
```

## Summary

After integration:
- ✅ Real-time task updates in frontend
- ✅ Automatic reconnection on disconnect
- ✅ Connection status indicator
- ✅ Toast notifications for updates
- ✅ Works with multiple tabs/windows
- ✅ Production-ready with auth and WSS
