module configui.dui.banner;

import dew;
import dui.controls.button : StyledButton;
import dui.display.text : Label;
import dui.theme : ButtonVariant, LabelStyle;
import std.format : format;
import std.path : baseName, dirName;
import std.process : browse;
import uniconfig.core;

/// Format chrome above the config form.
Widget buildDocumentBanner(const OpenedDocument doc) @trusted
{
    Widget[] kids;
    auto title = doc.profile.title.length ? doc.profile.title : baseName(doc.path);
    kids ~= Label(title, LabelStyle.title2);
    kids ~= Label(format("%s  ·  %s", formatName(doc.format),
            doc.profile.id.length ? doc.profile.id : "on-the-fly"), LabelStyle.caption);

    Widget[] links;
    auto spec = formatSpecUrl(doc.format);
    if (spec.length)
        links ~= linkBtn("Format spec", spec);
    links ~= linkBtn("Codec source", "https://github.com/dev-centr/uniconfig-core");
    links ~= StyledButton("Open file folder", ButtonVariant.bordered, () @trusted { browse(dirName(doc.path)); });
    if (doc.profile.repositoryClosedSource)
        links ~= Label("Repository: closed source", LabelStyle.caption);
    else if (doc.profile.repositoryUrl.length)
        links ~= linkBtn("Publisher repository", doc.profile.repositoryUrl);
    kids ~= HStack(links).spacing(8).alignItems(AlignItems.Center);
    return VStack(kids).spacing(6).padding(8).width(Length.percent(100)).alignItems(AlignItems.Start);
}

private Widget linkBtn(string label, string url) @trusted
{
    return StyledButton(label, ButtonVariant.bordered, () @trusted { browse(url); });
}
