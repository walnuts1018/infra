FROM golang:1.27.5@sha256:3e9fdd830830e9c6005d172aefd8a14aa1fd193c9975c6cb244b7810173f6d1a AS build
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
