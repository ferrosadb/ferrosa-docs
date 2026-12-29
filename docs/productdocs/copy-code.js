// Adds a "Copy" button to every command block of the product documentation.
// Blocks with the class "output" show what a command prints, so they get none.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('.listingblock:not(.output) > .content').forEach(function (content) {
    var code = content.querySelector('pre');
    var button = document.createElement('button');
    button.type = 'button';
    button.className = 'copy-btn';
    button.textContent = 'Copy';
    button.setAttribute('aria-label', 'Copy code to clipboard');
    function show(text) {
      button.textContent = text;
      setTimeout(function () { button.textContent = 'Copy'; }, 1500);
    }
    button.addEventListener('click', function () {
      if (!navigator.clipboard) { show('Select and copy'); return; }
      navigator.clipboard.writeText(code.textContent).then(
        function () { show('Copied'); },
        function (error) { console.error('copy failed', error); show('Copy failed'); }
      );
    });
    content.appendChild(button);
  });
});
