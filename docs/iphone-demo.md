# iPhone + Windows дээр UB Transit суулгах

UB Transit нь Flutter апп. Windows дээр Safari-д нээсэн хувилбар нь загвар болон үйлдлийг түр үзэх вэб build байсан. Утасны үндсэн аппыг нээж харуулахын тулд iOS хувилбарыг тусад нь build хийж, Apple-ийн төхөөрөмжийн зөвшөөрөлтэйгээр суулгана.

## 1. iPhone-д зориулсан файл гаргах

Өөрийн Mac байхгүй үед энэ репогийн **GitHub Actions → Build iPhone demo → Run workflow** хэсгийг ашиглана. GitHub-ийн macOS орчин Flutter/Xcode ашиглан native release build хийж, **UB-Transit-unsigned.ipa** файл гаргана.

- Workflow нь зөвхөн гараар эхлүүлнэ; commit бүрд автоматаар ажиллахгүй.
- GitHub-ийн account дахь Actions минут, artifact хадгалалтын боломж хэрэглэгдэнэ. Quota/billing хаалттай байвал workflow ажиллахгүй; төлбөрийн тохиргоог өөрчлөх шаардлагагүй.
- Apple ID, нууц үг болон signing certificate-ийг workflow-д оруулахгүй.
- **Зөвхөн ногоон, амжилттай дууссан run-ийн artifact-ийг** татна. Pipeline бэлтгэгдсэн байх нь build амжилттай болсон гэсэн үг биш.
- Artifact нь 7 хоног хадгалагдана. SHA-256 checksum нь тухайн run-ийн summary дээр гарна.

Энэ файл нь кодын гарын үсэггүй учраас Safari-д дарж шууд суухгүй. Дараах алхмаар өөрийн iPhone-д зориулж гарын үсэг зурж суулгана.

## 2. Windows-оос өөрийн iPhone-д суулгах

1. [Sideloadly-ийн албан ёсны сайт](https://sideloadly.io/)-ын Windows тохиргоог дагана. Тус сайт Windows-д Apple-ийн вэб хувилбарын iTunes болон iCloud шаарддаг гэж заасан. Apple-ийн installer-ийн холбоосууд нь мөн тэр хуудсанд бий.
2. iPhone-оо USB кабелиар компьютерт холбоно. **Trust This Computer** гарвал өөрөө зөвшөөрнө.
3. Sideloadly дээр өөрийн төхөөрөмж болон **UB-Transit-unsigned.ipa** файлыг сонгоно.
4. Өөрийн Apple ID-гаар өөрөө баталгаажуулж суулгана. Нууц үг, баталгаажуулах кодыг чат, GitHub эсвэл эх кодод оруулахгүй.
5. Sideloadly-ийн албан ёсны зааврын дагуу iPhone-ийн Developer Mode болон developer profile-ийг өөрөө тохируулна.
6. Утасны дэлгэц дээрх **UB Transit** дүрсийг дарж нээнэ. Багшдаа хайлт, тээврийн шүүлтүүр, аяллын дэлгэрэнгүй, хадгалсан аялал болон хэлний сонголтыг үзүүлнэ.

**Үнэгүй Apple ID-гаар суулгасан аппын provisioning 7 хоног хүчинтэй.** Дараа нь дахин гарын үсэг зурж суулгах буюу Sideloadly-ийн refresh үйлдлийг ашиглана. Энэ нь App Store/TestFlight-д нийтэлсэн хувилбар биш. USB-ийн холболт, provisioning болон аппын утсан дээр нээгдэхийг төхөөрөмжийн эзэн баталгаажуулна.

Суулгасан native аппын жишээ хайлт болон локал хадгалалт компьютер унтарсан үед ажиллана. Газрын зураг болон операторын сайт нээхэд интернэт хэрэгтэй. Тээврийн цаг, үнэ нь өмнөхтэй адил жишээ өгөгдөл байна.

## Mac ашиглах боломж гарвал

[Flutter-ийн iOS тохиргоо](https://docs.flutter.dev/platform-integration/ios/setup)-г дагаж Xcode болон Flutter-ээ бэлтгэнэ. iPhone-оо холбоод төслийн хавтас дотор:

```sh
flutter create --platforms=ios --org=mn.ubtransit .
flutter pub get
flutter run
```

Xcode-д өөрийн Apple ID болон development team-ийг сонгон төхөөрөмж дээр ажиллуулна.

## Лавлагаа

- [Flutter iOS setup](https://docs.flutter.dev/platform-integration/ios/setup)
- [Flutter iOS release build](https://docs.flutter.dev/deployment/ios)
- [GitHub macOS hosted runners](https://docs.github.com/en/actions/concepts/runners/github-hosted-runners)
- [Sideloadly official FAQ](https://sideloadly.io/faq)
- [Apple Personal Team-ийн хугацаа ба хязгаар](https://developer.apple.com/help/account/basics/about-your-developer-account)
