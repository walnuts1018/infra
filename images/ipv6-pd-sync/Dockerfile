FROM golang:1.27.3@sha256:e519d3b0a5b285e5aa53ab9eef02bc6bbb9cb04608389b743a136a9ce75f0d1e AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /ipv6-pd-sync .

FROM scratch
COPY --from=build --chmod=0555 /ipv6-pd-sync /ipv6-pd-sync
USER 65532:65532
ENTRYPOINT ["/ipv6-pd-sync"]
CMD ["controller"]
