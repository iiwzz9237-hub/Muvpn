# syntax=docker/dockerfile:1
# Muvpn v2.0 | Render Linux amd64. Set UUID at runtime only.
FROM golang:1.27.5-alpine AS build
WORKDIR /build
RUN apk add --no-cache curl unzip ca-certificates && \
    curl -fsSL --retry 3 https://github.com/XTLS/Xray-core/releases/download/v26.12.31/Xray-linux-64.zip -o x.zip && \
    echo '0bbcb82064445b3bac014f36769a5edb0450572648663980b37348c4ecd2b6dd  x.zip' | sha256sum -c - && \
    unzip x.zip xray && chmod 755 xray

COPY <<'CHECKPAGE' /build/check.html
<!doctype html>
<html lang="fa" dir="rtl">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>تست شبکه | Muvpn</title>
<style>
*{box-sizing:border-box}body{max-width:510px;margin:auto;background:#0a1014;color:#f5fbff;font:15px/1.95 Tahoma,Arial,sans-serif;padding:26px 18px}
header,.tag,.score,.top{display:flex;align-items:center;justify-content:space-between;gap:8px}
header{color:#afc2ce;font-size:13px;margin:0 0 30px}
bdi{font:700 19px Arial;color:white}
.tag{color:#78efd0;font:bold 12px Arial;background:#15332e;border-radius:6px;padding:5px 8px}
h1{font-size:24px;margin:0}
p{margin:5px 0 16px;color:#b1c2cc}
section{margin:12px 0;border-radius:18px;border:1px solid #2c3841;background:#141c22;padding:16px}
h2{font-size:17px;margin:0;line-height:1.55}
.score{direction:ltr;margin:16px 0 6px}
i{border-radius:8px;background:#33404a;min-height:8px;flex:1}
.ok{background:#78efd0}.bad{background:#faac80}
.run{background:#bbdff3}
small{display:block;color:#a6bbc9;font-size:13px}
button{color:#78efd0;background:#030505;border:1px solid #4d9c8b;border-radius:13px;font:inherit;font-weight:700;width:100%;margin-top:5px;padding:11px;cursor:pointer}
button:disabled{opacity:.6}output{color:#7aebce;display:block;margin:16px 0 8px}
strong{font:600 16px monospace;direction:ltr}
ul{color:#a6bbc9;font-size:13px;padding:12px 20px 0 0;border-top:1px solid #2c3841}
</style>
<header><div class="top" dir="ltr"><bdi>Muvpn</bdi><span class="tag">V2</span></div>بدون نیاز به شناسه</header>
<h1>تست مسیر روی همین شبکه</h1>
<p>VPN را خاموش کن. فقط به شبکه‌ای وصل باش که می‌خواهی امتحان کنی، بعد دکمهٔ تست را بزن.</p>
<main id="cards"></main>
<button id="go">شروع تست</button>
<output id="result" aria-live="polite"></output>
<ul>
<li>هر نوار نمایندهٔ یک تلاش است. سبز یعنی پاسخ رسید و نارنجی یعنی آزمایش ناموفق بود. زمان‌ها فقط برای مقایسهٔ همان مسیر در شبکه‌های مختلف‌اند.</li>
<li>این تست برقراری WebSocket و درخواست‌های دریافت و ارسال XHTTP را تا همین سرویس می‌سنجد. ورود با UUID، سرعت دانلود و اینترنت خروجی را بررسی نمی‌کند.</li>
<li>برای مقایسه، بعد از تغییر شبکه صفحه را دوباره باز کن و تست را تکرار کن. برای عوض کردن مسیر باید در برنامه کانفیگ مربوط به آن را انتخاب کنی.</li>
</ul>
<script>
'use strict';
const byId=id=>document.getElementById(id);
const run=byId('go'),out=byId('result');
const routes=[
 {name:'WebSocket',caption:'اتصال اولیه به /ws',check:checkWS},
 {name:'XHTTP',caption:'دریافت و ارسال روی /xhttp',check:checkXH}
];
routes.forEach((r,i)=>{
 const el=document.createElement('section');
 el.innerHTML='<div class="top"><h2>'+r.name+'</h2><strong dir="ltr">– / 3</strong></div><div class="score"><i></i><i></i><i></i></div><small>'+r.caption+'</small>';
 byId('cards').appendChild(el);r.card=el;
});
function checkWS(){
 return new Promise((resolve,reject)=>{
  const w=new WebSocket((location.protocol==='https:'?'wss://':'ws://')+location.host+'/ws');
  const stop=setTimeout(()=>{reject();w.close()},6500);
  let settle;
  w.onopen=()=>{
   clearTimeout(stop);
   const opened=performance.now();
   settle=setTimeout(()=>{if(w.readyState===1)resolve(opened);else reject();w.close()},500);
  };
  w.onerror=w.onclose=()=>{clearTimeout(stop);clearTimeout(settle);reject()};
 });
}
async function checkXH(){
 const ctrl=new AbortController(),timer=setTimeout(()=>ctrl.abort(),6500);
 try{
  const path='/xhttp/'+Array.from(crypto.getRandomValues(new Uint8Array(16)),b=>b.toString(16).padStart(2,'0')).join('');
  const opts={cache:'no-store',credentials:'omit',signal:ctrl.signal,referrerPolicy:'same-origin',referrer:location.origin+'/?x_padding='+'X'.repeat(320)};
  const down=await fetch(path,opts);
  if(down.status!==200||!down.headers.get('Content-Type')?.includes('text/event-stream'))throw Error();
  const up=await fetch(path+'/0',{...opts,method:'POST',body:new Uint8Array([0])});
  if(up.status!==200)throw Error();
 }finally{clearTimeout(timer);ctrl.abort()}
}
async function test(r){
 const cells=r.card.querySelectorAll('i'),text=r.card.querySelector('small');
 for(let i=0;i<3;i++){
  const t=performance.now();cells[i].className='run';
  try{const end=await r.check();r.times.push(Math.round((end||performance.now())-t));cells[i].className='ok'}
  catch{cells[i].className='bad'}
  r.card.querySelector('strong').textContent=r.times.length+' / '+(i+1);
  text.textContent=r.times.length?'زمان موفق (میلی‌ثانیه)  '+r.times.join('، '):'هنوز پاسخ موفقی نرسیده';
  if(i<2)await new Promise(resolve=>setTimeout(resolve,450))
 }
}
run.onclick=async()=>{
 run.disabled=true;run.textContent='در حال تست…';out.textContent='';
 for(const r of routes){
  r.times=[];r.card.querySelectorAll('i').forEach(cell=>cell.className='');
  r.card.querySelector('strong').textContent='– / 3';r.card.querySelector('small').textContent=r.caption;
 }
 try{
  await Promise.all(routes.map(test));
  const [a,b]=routes.map(r=>r.times.length);
  out.textContent=(!a&&!b)?'هیچ‌کدام جواب نداد. وضعیت سرویس را در رندر ببین و روی یک شبکهٔ دیگر هم امتحان کن.':
   (b>a?'اول XHTTP را با حالت packet-up امتحان کن، اگر برنامه‌ات از آن پشتیبانی می‌کند.':'اول WebSocket را امتحان کن.')+
   (Math.max(a,b)<3?' در این آزمایش هر دو مسیر خطا داشتند.':'');
 }finally{run.disabled=false;run.textContent='تکرار تست'}
};
</script></html>
CHECKPAGE
COPY <<'GOFILE' /build/main.go
// Muvpn v2 • one public HTTP listener behind Render TLS.
// Xray gets both configurations over stdin. UUID is never passed in argv or printed.
package main

import (
	"context"
	_ "embed"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"os/exec"
	"os/signal"
	"regexp"
	"strconv"
	"strings"
	"syscall"
	"time"
)

//go:embed check.html
var page []byte

const wsAddr = "127.0.0.1:21481"
const httpAddr = "127.0.0.1:21482"
const coreConfig = `{
 "log":{"access":"none","loglevel":"error"},
 "policy":{"levels":{"0":{"handshake":15,"connIdle":300,"uplinkOnly":5,"downlinkOnly":10}}},
 "inbounds":[
  {"listen":"127.0.0.1","port":21481,"tag":"ws","protocol":"vless",
   "settings":{"clients":[{"id":"@ID@"}],"decryption":"none"},
   "streamSettings":{"network":"ws","wsSettings":{"path":"/ws","heartbeatPeriod":30}}},
  {"listen":"127.0.0.1","port":21482,"tag":"xh","protocol":"vless",
   "settings":{"clients":[{"id":"@ID@"}],"decryption":"none"},
   "streamSettings":{"network":"xhttp","xhttpSettings":{"path":"/xhttp","mode":"packet-up"}}}
 ],
 "outbounds":[{"protocol":"freedom","tag":"direct",
   "streamSettings":{"sockopt":{"domainStrategy":"UseIPv4"}},
   "settings":{"firewall":[
    {"action":"block","port":"25,465,587","delay":0,"logLevel":"none"},
    {"action":"block","delay":0,"logLevel":"none",
     "ip":["0.0.0.0/8","10.0.0.0/8","100.64.0.0/10","127.0.0.0/8","169.254.0.0/16","172.16.0.0/12","192.0.0.0/24","192.168.0.0/16","198.18.0.0/15","224.0.0.0/3","::/128","::1/128","fc00::/7","fe80::/10","ff00::/8"]}
   ]}}]
}`

// Short-lived test client. No test port is exposed outside this container.
const testConfig = `{
 "log":{"access":"none","loglevel":"error"},
 "inbounds":[
  {"tag":"local-ws","listen":"127.0.0.1","port":21483,"protocol":"socks","settings":{"udp":false}},
  {"tag":"local-xh","listen":"127.0.0.1","port":21484,"protocol":"socks","settings":{"udp":false}}
 ],
 "outbounds":[
  {"tag":"ws","protocol":"vless","settings":{"address":"127.0.0.1","port":@PORT@,"id":"@ID@","encryption":"none"},
   "streamSettings":{"network":"ws","wsSettings":{"path":"/ws"}}},
  {"tag":"xh","protocol":"vless","settings":{"address":"127.0.0.1","port":@PORT@,"id":"@ID@","encryption":"none"},
   "streamSettings":{"network":"xhttp","xhttpSettings":{"path":"/xhttp","mode":"packet-up"}}}
 ],
 "routing":{"rules":[
  {"type":"field","inboundTag":["local-ws"],"outboundTag":"ws"},
  {"type":"field","inboundTag":["local-xh"],"outboundTag":"xh"}
 ]}
}`

func parseID(s string) string {
	s = strings.Trim(strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(s), "UUID=")), "'\"")
	s = strings.ToLower(strings.TrimSpace(s))
	if regexp.MustCompile("^[0-9a-f]{32}$").MatchString(s) {
		s = s[:8] + "-" + s[8:12] + "-" + s[12:16] + "-" + s[16:20] + "-" + s[20:]
	}
	if !regexp.MustCompile("^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$").MatchString(s) ||
		s == "00000000-0000-0000-0000-000000000000" {
		return ""
	}
	return s
}

func start(ctx context.Context, config string) (*exec.Cmd, error) {
	cmd := exec.CommandContext(ctx, "xray", "run", "-format", "json", "-c", "stdin:")
	cmd.Stdin = strings.NewReader(config)
	cmd.Env = []string{"GOMAXPROCS=2", "GOMEMLIMIT=280MiB", "PATH=/usr/local/bin:/usr/bin:/bin"}
	// No raw Xray logs (they can contain client IDs and destination addresses).
	cmd.Stdout = nil
	cmd.Stderr = nil
	return cmd, cmd.Start()
}

func ready(addr string) bool {
	c, e := net.DialTimeout("tcp4", addr, 350*time.Millisecond)
	if e != nil {
		return false
	}
	c.Close()
	return true
}
func waitPorts(ctx context.Context, a, b string) bool {
	for i := 0; i < 100; i++ {
		if ready(a) && ready(b) {
			return true
		}
		select {
		case <-ctx.Done():
			return false
		case <-time.After(100 * time.Millisecond):
		}
	}
	return false
}

func forward(addr string) *httputil.ReverseProxy {
	t := &http.Transport{
		DialContext:        (&net.Dialer{Timeout: 3 * time.Second, KeepAlive: 30 * time.Second}).DialContext,
		DisableCompression: true, MaxIdleConnsPerHost: 24, IdleConnTimeout: 60 * time.Second,
		ResponseHeaderTimeout: 25 * time.Second,
	}
	return &httputil.ReverseProxy{
		Transport: t, FlushInterval: -1,
		Rewrite: func(p *httputil.ProxyRequest) {
			p.Out.URL.Scheme = "http"
			p.Out.URL.Host = addr
			p.Out.Host = p.In.Host
			p.Out.Header.Del("Accept-Encoding")
			p.Out.Header.Del("X-Real-IP")
			p.Out.Header.Del("CF-Connecting-IP")
		},
		ModifyResponse: func(r *http.Response) error {
			r.Header.Set("Cache-Control", "no-store, no-transform")
			r.Header.Set("X-Accel-Buffering", "no")
			return nil
		},
		ErrorLog:     log.New(io.Discard, "", 0),
		ErrorHandler: func(w http.ResponseWriter, _ *http.Request, _ error) { http.Error(w, "upstream unavailable", 502) },
	}
}

func gateway() http.Handler {
	ws, xh := forward(wsAddr), forward(httpAddr)
	slots := make(chan struct{}, 192)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		p := r.URL.Path
		w.Header().Set("X-Content-Type-Options", "nosniff")
		if p == "/check" && (r.Method == "HEAD" || r.Method == "GET") {
			w.Header().Set("Content-Type", "text/html; charset=utf-8")
			w.Header().Set("Cache-Control", "no-store")
			w.Header().Set("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self' wss: ws:; frame-ancestors 'none'; form-action 'none'; base-uri 'none'")
			w.Write(page)
			return
		}
		if p == "/healthz" || p == "/" {
			w.Header().Set("Cache-Control", "no-store")
			if r.Method != "GET" && r.Method != "HEAD" {
				w.WriteHeader(405)
				return
			}
			if p == "/healthz" && !(ready(wsAddr) && ready(httpAddr)) {
				http.Error(w, "not ready", 503)
				return
			}
			fmt.Fprintln(w, "Muvpn v2 OK")
			return
		}
		select {
		case slots <- struct{}{}:
			defer func() { <-slots }()
		default:
			w.WriteHeader(503)
			return
		}
		switch {
		case p == "/ws" && r.Method == "GET" && strings.EqualFold(r.Header.Get("Upgrade"), "websocket"):
			ws.ServeHTTP(w, r)
		case strings.HasPrefix(p, "/xhttp/") && (r.Method == "GET" || r.Method == "POST") && r.Header.Get("Upgrade") == "":
			if r.ContentLength > 2<<20 {
				w.WriteHeader(413)
				return
			}
			if r.Body != http.NoBody {
				r.Body = http.MaxBytesReader(w, r.Body, 2<<20)
			}
			xh.ServeHTTP(w, r)
		default:
			http.NotFound(w, r)
		}
	})
}

// Startup-only, independent from readiness. A test failure never loops or triggers a restart.
func probe(ctx context.Context, name, proxy string) {
	startTime := time.Now()
	t := &http.Transport{DisableKeepAlives: true}
	if proxy != "" {
		t.Proxy = http.ProxyURL(&url.URL{Scheme: "socks5", Host: proxy})
	}
	c := &http.Client{Transport: t, Timeout: 10 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	req, _ := http.NewRequestWithContext(ctx, "HEAD", "https://render.com/robots.txt", nil)
	res, err := c.Do(req)
	if err != nil {
		log.Printf("CHECK %s FAILED", name)
		return
	}
	res.Body.Close()
	log.Printf("CHECK %s OK HTTP=%d ms=%d", name, res.StatusCode, time.Since(startTime).Milliseconds())
}

func diagnostics(parent context.Context, id, port string) {
	ctx, cancel := context.WithTimeout(parent, 35*time.Second)
	defer cancel()
	dnsCtx, stop := context.WithTimeout(ctx, 5*time.Second)
	ips, err := net.DefaultResolver.LookupIP(dnsCtx, "ip4", "render.com")
	stop()
	if err != nil || len(ips) == 0 {
		log.Print("CHECK DNS FAILED")
	} else {
		log.Print("CHECK DNS OK")
	}
	cfg := strings.NewReplacer("@ID@", id, "@PORT@", port).Replace(testConfig)
	client, e := start(ctx, cfg)
	if e != nil {
		log.Print("CHECK CLIENT FAILED")
		return
	}
	defer func() { client.Process.Kill(); client.Wait() }()
	if !waitPorts(ctx, "127.0.0.1:21483", "127.0.0.1:21484") {
		log.Print("CHECK CLIENT NOT_READY")
		return
	}
	done := make(chan bool, 3)
	for name, addr := range map[string]string{"HTTPS": "", "WS": "127.0.0.1:21483", "XHTTP": "127.0.0.1:21484"} {
		go func(n, a string) { probe(ctx, n, a); done <- true }(name, addr)
	}
	for i := 0; i < 3; i++ {
		<-done
	}
}

func run() int {
	id := parseID(os.Getenv("UUID"))
	os.Unsetenv("UUID")
	if id == "" {
		log.Print("INVALID UUID: supply a private UUID in Render Environment")
		return 1
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = "10000"
	}
	n, e := strconv.Atoi(port)
	if e != nil || n < 1024 || n > 65535 || (n >= 21481 && n <= 21484) {
		log.Print("INVALID PORT")
		return 1
	}
	port = strconv.Itoa(n)
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	stop := make(chan os.Signal, 1)
	signal.Notify(stop, syscall.SIGTERM, os.Interrupt)
	defer signal.Stop(stop)
	core, err := start(ctx, strings.ReplaceAll(coreConfig, "@ID@", id))
	if err != nil {
		log.Print("XRAY START FAILED")
		return 1
	}
	exited := make(chan struct{})
	go func() { core.Wait(); close(exited); cancel() }()
	defer func() { cancel(); <-exited }()
	if !waitPorts(ctx, wsAddr, httpAddr) {
		log.Print("XRAY NOT_READY")
		return 1
	}
	server := &http.Server{Handler: gateway(), ReadHeaderTimeout: 10 * time.Second, IdleTimeout: 90 * time.Second,
		MaxHeaderBytes: 32 << 10, ErrorLog: log.New(io.Discard, "", 0)}
	ln, err := net.Listen("tcp4", "0.0.0.0:"+port)
	if err != nil {
		log.Print("PORT BIND FAILED")
		return 1
	}
	failed := make(chan struct{})
	go func() { server.Serve(ln); close(failed) }()
	log.Print("MUVPN V2 READY | /ws + /xhttp | /healthz")
	if os.Getenv("SELF_TEST") != "0" {
		go diagnostics(ctx, id, port)
	}
	select {
	case <-stop:
		drain, end := context.WithTimeout(context.Background(), 4*time.Second)
		defer end()
		server.Shutdown(drain)
		return 0
	case <-exited:
		log.Print("XRAY STOPPED")
		server.Close()
		return 1
	case <-failed:
		log.Print("HTTP STOPPED")
		return 1
	}
}
func main() { log.SetFlags(0); os.Exit(run()) }
GOFILE
RUN CGO_ENABLED=0 GOTOOLCHAIN=local go build -buildvcs=false -trimpath -ldflags="-s -w" -o /build/gateway /build/main.go

FROM alpine:3.23
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build /build/xray /usr/local/bin/xray
COPY --from=build /build/gateway /usr/local/bin/gateway
USER 10001:10001
ENV GOMAXPROCS=2 GOMEMLIMIT=96MiB
EXPOSE 10000
ENTRYPOINT ["/usr/local/bin/gateway"]
