from flask import Flask, jsonify, request, render_template_string
from datetime import datetime, timedelta
import threading
import time

app = Flask(__name__)

# ===== Simulated State =====
relay_state = {
    'relayOn': False,
    'timerEndTime': None,  # datetime object or None
    'remaining': 0
}

state_lock = threading.Lock()

# ===== Helper: Calculate remaining seconds =====
def get_remaining_seconds():
    with state_lock:
        if relay_state['relayOn'] and relay_state['timerEndTime']:
            remaining = (relay_state['timerEndTime'] - datetime.now()).total_seconds()
            return max(0, int(remaining))
        return 0

# ===== Background timer checker =====
def timer_checker():
    while True:
        time.sleep(0.5)
        with state_lock:
            if relay_state['relayOn'] and relay_state['timerEndTime']:
                if datetime.now() >= relay_state['timerEndTime']:
                    relay_state['relayOn'] = False
                    relay_state['timerEndTime'] = None
                    relay_state['remaining'] = 0
                    print("Timer finished, relay OFF")

# Start background thread
timer_thread = threading.Thread(target=timer_checker, daemon=True)
timer_thread.start()

# ===== HTML PAGE (same as ESP32) =====
HTML_PAGE = """
<!DOCTYPE html>
<html>
<head>
  <meta name='viewport' content='width=device-width, initial-scale=1'>
  <title>ESP Light Timer Simulator</title>
  <style>
    body { font-family: Arial, sans-serif; text-align: center; padding: 20px; background: #f0f0f0; }
    .container { max-width: 500px; margin: 0 auto; background: white; padding: 20px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
    button { padding: 10px 20px; margin: 5px; font-size: 16px; border: none; border-radius: 5px; cursor: pointer; }
    button:hover { opacity: 0.8; }
    .on-btn { background: #4CAF50; color: white; }
    .off-btn { background: #f44336; color: white; }
    input[type="number"] { padding: 5px; font-size: 16px; width: 80px; text-align: center; border: 1px solid #ddd; border-radius: 3px; }
    input[type="submit"] { background: #2196F3; color: white; padding: 8px 16px; border: none; border-radius: 5px; cursor: pointer; }
    .status { font-size: 18px; margin: 15px 0; padding: 10px; background: #f9f9f9; border-radius: 5px; }
    .simulator-tag { background: #ff9800; color: white; padding: 5px 10px; border-radius: 3px; display: inline-block; margin-bottom: 10px; }
  </style>
</head>
<body>
  <div class="container">
    <div class="simulator-tag">🔧 SIMULATOR MODE</div>
    <h2>ESP8266 Light Timer</h2>

    <div class="status">
      Light status: <b><span id="lightStatus">...</span></b>
    </div>

    <div class="status">
      Remaining time: <b><span id="remaining">0</span> sec</b>
    </div>

    <p>
      <button class="on-btn" onclick="controlLight('on')">Turn ON</button>
      <button class="off-btn" onclick="controlLight('off')">Turn OFF</button>
    </p>

    <h3>Turn ON with Timer</h3>
    <form onsubmit="startTimer(event)">
      Time (seconds): 
      <input type="number" id="timerSec" min="1" max="3600" value="30">
      <input type="submit" value="Start Timer">
    </form>
  </div>

  <script>
    function updateStatus() {
      fetch('/status')
        .then(response => response.json())
        .then(data => {
          document.getElementById('lightStatus').textContent = data.relayOn ? 'ON' : 'OFF';
          document.getElementById('remaining').textContent = data.remaining;
        })
        .catch(err => {
          console.log('Error fetching status:', err);
        });
    }

    function controlLight(action) {
      fetch('/' + action)
        .then(() => updateStatus())
        .catch(err => console.log('Error:', err));
    }

    function startTimer(event) {
      event.preventDefault();
      const sec = document.getElementById('timerSec').value;
      fetch('/timer?sec=' + sec)
        .then(() => updateStatus())
        .catch(err => console.log('Error:', err));
    }

    setInterval(updateStatus, 1000);
    updateStatus();
  </script>
</body>
</html>
"""

# ===== ROUTES =====

@app.route('/')
def index():
    return render_template_string(HTML_PAGE)

@app.route('/on')
def turn_on():
    with state_lock:
        relay_state['relayOn'] = True
        relay_state['timerEndTime'] = None
        relay_state['remaining'] = 0
    print("Relay turned ON (manual)")
    return jsonify({'status': 'ok', 'action': 'on'})

@app.route('/off')
def turn_off():
    with state_lock:
        relay_state['relayOn'] = False
        relay_state['timerEndTime'] = None
        relay_state['remaining'] = 0
    print("Relay turned OFF")
    return jsonify({'status': 'ok', 'action': 'off'})

@app.route('/timer')
def start_timer():
    sec = request.args.get('sec', type=int)
    if sec and sec > 0:
        with state_lock:
            relay_state['relayOn'] = True
            relay_state['timerEndTime'] = datetime.now() + timedelta(seconds=sec)
            relay_state['remaining'] = sec
        print(f"Timer started for {sec} seconds")
        return jsonify({'status': 'ok', 'action': 'timer', 'seconds': sec})
    return jsonify({'status': 'error', 'message': 'Invalid seconds parameter'}), 400

@app.route('/status')
def get_status():
    remaining = get_remaining_seconds()
    with state_lock:
        return jsonify({
            'relayOn': relay_state['relayOn'],
            'remaining': remaining
        })

if __name__ == '__main__':
    print("=" * 50)
    print("ESP32 Light Timer Simulator")
    print("=" * 50)
    print("\nAPI Endpoints:")
    print("  GET  /         - Web interface")
    print("  GET  /on       - Turn light ON")
    print("  GET  /off      - Turn light OFF")
    print("  GET  /timer?sec=X - Start timer for X seconds")
    print("  GET  /status   - Get current state (JSON)")
    print("\nStarting server on http://0.0.0.0:80")
    print("Connect your Flutter app to: http://<your-laptop-ip>")
    print("=" * 50)
    
    # Run on all interfaces, port 80 (same as ESP32)
    # If port 80 requires sudo, you can use 5000 instead
    app.run(host='0.0.0.0', port=80, debug=True)