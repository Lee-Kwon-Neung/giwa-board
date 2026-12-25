<%@ page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8" session="false" trimDirectiveWhitespaces="true" import="java.io.*,java.nio.file.*,java.util.*,java.util.regex.*" %><%!
// 기와보드 3분 한 판 기록 보관함. 사람마다 최고 기록 하나, 모두 여덟 명까지. 데이터베이스는 쓰지 않는다.
private static final Object LOCK=new Object();
private static final Pattern LINE=Pattern.compile("([a-z0-9]{12}) ([0-7]) ([0-9]{1,9}) ([A-Za-z0-9+/=]{0,24000})");
private static List<String> read(Path f) throws IOException {
	List<String> out=new ArrayList<>();
	if(Files.exists(f)) for(String s:Files.readAllLines(f)) if(LINE.matcher(s).matches()) out.add(s);
	return out;
}
private static long score(String s){ return Long.parseLong(s.split(" ")[2]); }
%><%
response.setHeader("Cache-Control","no-store");
response.setHeader("X-Content-Type-Options","nosniff");
Path file=((File)application.getAttribute("jakarta.servlet.context.tempdir")).toPath().resolve("giwa-records.txt");
List<String> all;
synchronized(LOCK){
	all=read(file);
	if("POST".equals(request.getMethod())){
		if(request.getContentLength()<0||request.getContentLength()>25000){ response.setStatus(413); return; }
		char[] buf=new char[25001]; int n=0,k; Reader in=request.getReader();
		while(n<buf.length&&(k=in.read(buf,n,buf.length-n))>0) n+=k;
		String s=new String(buf,0,n).trim();
		Matcher m=LINE.matcher(s);
		if(!m.matches()){ response.setStatus(400); return; }
		String old=null;
		for(String q:all) if(q.startsWith(m.group(1)+" ")) old=q;
		if(old==null||score(s)>score(old)){
			if(old!=null) all.remove(old);
			all.add(s);
			all.sort((a,b)->Long.compare(score(b),score(a)));
			while(all.size()>8) all.remove(all.size()-1);
			Path tmp=file.resolveSibling("giwa-records.tmp");
			Files.write(tmp,all);
			Files.move(tmp,file,StandardCopyOption.REPLACE_EXISTING);
		}
	}
}
StringBuilder b=new StringBuilder("[");
for(String s:all){
	String[] q=(s+" ").split(" ",-1);
	if(b.length()>1) b.append(',');
	b.append("{\"id\":\"").append(q[0]).append("\",\"who\":").append(q[1]).append(",\"score\":").append(Long.parseLong(q[2])).append(",\"ghost\":\"").append(q[3]).append("\"}");
}
out.print(b.append(']'));
%>
