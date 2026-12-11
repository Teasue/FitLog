from http.server import BaseHTTPRequestHandler, HTTPServer
import json, sys

class H(BaseHTTPRequestHandler):
    def do_POST(self):
        n = int(self.headers.get('content-length', 0))
        body = self.rfile.read(n)
        try:
            req = json.loads(body)
            model = req.get('model')
            msgs = len(req.get('messages', []))
        except Exception:
            model, msgs = '?', 0
        with open('/tmp/mock_openai.log', 'a') as f:
            f.write(f"POST {self.path} model={model} messages={msgs} auth={self.headers.get('authorization')}\n")
        out = {"choices": [{"message": {"role": "assistant",
               "content": "1. 早餐加 2 个鸡蛋和 200ml 牛奶，蛋白即可达标。\n2. 周三、周五各安排一次推日训练。\n3. 下午 3 点前喝完 1L 水。\n今天也别忘了练。"}}]}
        raw = json.dumps(out, ensure_ascii=False).encode()
        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)
    def log_message(self, *a):
        pass

HTTPServer(('0.0.0.0', 8765), H).serve_forever()
