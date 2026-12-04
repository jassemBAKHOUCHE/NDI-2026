# 1) construction : compression de la page et assemblage
FROM alpine AS b
RUN apk add --no-cache nasm pigz
WORKDIR /w
COPY s.asm index.html ./
RUN pigz -11 -z -c index.html > page.zz && nasm -f bin s.asm -o s && chmod 555 s

# 2) image finale : un seul fichier
FROM scratch
COPY --from=b /w/s /s
USER 65534
ENTRYPOINT ["/s"]
