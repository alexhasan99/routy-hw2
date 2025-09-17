FROM erlang:26-alpine
RUN apk add --no-cache bash
WORKDIR /app

COPY scripts/boot.sh /usr/local/bin/boot
RUN chmod +x /usr/local/bin/boot && sed -i 's/\r$//' /usr/local/bin/boot

# källkod mountas som volume i compose; vi kör ändå en init-kopi så build funkar
COPY src /app/src

CMD ["bash","-lc","boot"]
